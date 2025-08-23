require "net/http"
require "json"
require "base64"

class GeminiHintService
  GEMINI_API_URL = "https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent"
  MAX_RETRIES = 3
  RETRY_DELAY = 1.0
  TIMEOUT = 30.0

  def initialize
    @api_key = ENV["GEMINI_API_KEY"] || Rails.application.credentials.gemini_api_key
    raise "Gemini API key not found" unless @api_key
  end

  # ゲームデータから直接ヒントを生成（画像なし版）
  def generate_hint_from_game_data(game_data)
    Rails.logger.info "🎮 ゲーム用ヒント生成開始"
    Rails.logger.info "🎯 ゲームデータ: #{game_data}"

    retries = 0

    begin
      prompt = build_game_prompt(game_data)
      request_body = build_text_only_request_body(prompt)

      response = call_gemini_api_with_retry(request_body, retries)

      if response[:success]
        hint_text = extract_hint_from_response(response[:data])
        
        Rails.logger.info "✅ ゲーム用ヒント生成成功: #{hint_text}"
        
        {
          success: true,
          hint: hint_text,
          raw_response: response[:data]
        }
      else
        Rails.logger.warn "⚠️ ゲーム用ヒント生成失敗: #{response[:error]}"
        {
          success: false,
          error: response[:error],
          hint: generate_game_fallback_hint(game_data)
        }
      end

    rescue => e
      Rails.logger.error "💥 ゲーム用ヒント生成例外: #{e.message}"
      {
        success: false,
        error: e.message,
        hint: generate_game_fallback_hint(game_data)
      }
    end
  end

  # 画像とセンサーデータからヒントを生成（リトライ機能付き）
  def generate_hint(image_data, sensor_data)
    Rails.logger.info "🤖 Gemini API: ヒント生成開始"
    Rails.logger.info "📊 センサーデータ: #{sensor_data}"

    retries = 0

    begin
      prompt = build_prompt(sensor_data)
      request_body = build_request_body(prompt, image_data)

      response = call_gemini_api_with_retry(request_body, retries)

      if response[:success]
        hint_text = extract_hint_from_response(response[:data])
        Rails.logger.info "✅ Gemini API: ヒント生成成功 - #{hint_text}"
        {
          success: true,
          hint: hint_text,
          raw_response: response[:data]
        }
      else
        Rails.logger.error "❌ Gemini API: ヒント生成失敗 - #{response[:error]}"
        {
          success: false,
          error: response[:error],
          hint: generate_fallback_hint(sensor_data)
        }
      end
    rescue => e
      Rails.logger.error "💥 Gemini API: 例外発生 - #{e.message}"
      {
        success: false,
        error: e.message,
        hint: generate_fallback_hint(sensor_data)
      }
    end
  end

  private

  def build_game_prompt(game_data)
    <<~PROMPT
      あなたは古代の魔法探索ゲームの賢者AIです。
      ミミック（宝箱に化けた魔法生物）を見つけるための神秘的なヒントを生成してください。

      **現在の探索状況:**
      - 探索エリア: #{game_data[:current_location]}
      - 時刻: #{game_data[:time]}
      - エリア: #{game_data[:exploration_area]}
      - 発見確率: #{game_data[:mimic_probability]}
      - 過去のヒント: #{game_data[:previous_hints]}

      **ヒント生成ルール:**
      1. 1行で魅力的に（最大40文字）
      2. 魔法的で神秘的な表現を使用
      3. 絵文字を1つ含める（🔮✨🌟🗝️🌙⚡🍃など）
      4. 具体的な場所や物を示唆する
      5. 過去のヒントと重複しない内容にする

      **ミミックの特徴（参考）:**
      - 静かな場所を好む
      - 光を避ける傾向
      - 家具や装飾品に変身する
      - 金属的な響きを嫌う
      - 自然物の近くに潜む

      神秘的で詩的なヒントを1行で生成してください。
    PROMPT
  end

  def build_text_only_request_body(prompt)
    {
      contents: [
        {
          parts: [
            {
              text: prompt
            }
          ]
        }
      ],
      generationConfig: {
        temperature: 0.7,
        topK: 40,
        topP: 0.95,
        maxOutputTokens: 100,
      },
      safetySettings: [
        {
          category: "HARM_CATEGORY_HARASSMENT",
          threshold: "BLOCK_ONLY_HIGH"
        },
        {
          category: "HARM_CATEGORY_HATE_SPEECH", 
          threshold: "BLOCK_ONLY_HIGH"
        },
        {
          category: "HARM_CATEGORY_SEXUALLY_EXPLICIT",
          threshold: "BLOCK_ONLY_HIGH"
        },
        {
          category: "HARM_CATEGORY_DANGEROUS_CONTENT",
          threshold: "BLOCK_ONLY_HIGH"
        }
      ]
    }
  end

  def generate_game_fallback_hint(game_data)
    fallback_hints = [
      "🌟 静寂の中で金の輝きが微かに見える",
      "🔮 古い魔法の残り香が漂う場所を探せ", 
      "🗝️ 鍵の音色が風に乗って聞こえてくる",
      "🌙 月影が差す隠れた一角に潜んでいる",
      "✨ 時が止まったような神秘の空間にいる",
      "🍃 緑陰の奥で静かに佇んでいる",
      "⚡ 電気を避けて自然の調和を求めている"
    ]
    
    fallback_hints.sample
  end

  def build_prompt(sensor_data)
    data = sensor_data.is_a?(String) ? JSON.parse(sensor_data) : sensor_data

    prompt = <<~PROMPT
      あなたは宝探しゲームのAIアシスタントです。
      提供された画像またはローバーのセンサーデータを分析して、宝物（ミミック）を見つけるための1行ヒントを生成してください。

      **センサーデータ:**
      - 温度: #{data['temperature']}°C
      - 湿度: #{data['humidity']}%
      - 距離: #{data['distance']}cm
      - 移動方向: #{data['direction']}
      - 気圧: #{data['pressure']}hPa

      **ヒント生成ルール:**
      1. 1行で簡潔に（最大30文字）
      2. 神秘的で魅力的な表現を使用
      3. 画像の特徴とセンサーデータを使う
      4. 絵文字を1つ含める
      5. 宝探しの雰囲気を演出する

      例：
      "🔮 光る物体が北東の暖かい場所に潜んでいます"
      "⭐ 湿度の高い隅で古い魔法が脈動しています"
      "🗝️ 冷たい空気の中に金属の輝きを感知"

      画像とセンサーデータから1行ヒントを生成してください：
    PROMPT
  end

  def build_request_body(prompt, image_data)
    contents = [
      {
        parts: [
          { text: prompt }
        ]
      }
    ]

    # 画像データがある場合は追加
    if image_data.present?
      image_part = {
        inline_data: {
          mime_type: "image/jpeg",
          data: encode_image(image_data)
        }
      }
      contents[0][:parts] << image_part
    end

    {
      contents: contents,
      generationConfig: {
        temperature: 0.8,
        topK: 40,
        topP: 0.95,
        maxOutputTokens: 100,
        stopSequences: []
      },
      safetySettings: [
        {
          category: "HARM_CATEGORY_HARASSMENT",
          threshold: "BLOCK_MEDIUM_AND_ABOVE"
        },
        {
          category: "HARM_CATEGORY_HATE_SPEECH",
          threshold: "BLOCK_MEDIUM_AND_ABOVE"
        }
      ]
    }
  end

  def encode_image(image_data)
    if image_data.respond_to?(:read)
      # ファイルオブジェクトの場合
      Base64.strict_encode64(image_data.read)
    elsif image_data.is_a?(String)
      # 既にBase64エンコードされている場合はそのまま、そうでなければエンコード
      begin
        Base64.strict_decode64(image_data)
        image_data
      rescue ArgumentError
        Base64.strict_encode64(image_data)
      end
    else
      Base64.strict_encode64(image_data.to_s)
    end
  end

  # リトライ機能付きAPIコール
  def call_gemini_api_with_retry(request_body, retries = 0)
    call_gemini_api(request_body)
  rescue Net::TimeoutError, Net::OpenTimeout, Net::ReadTimeout => e
    if retries < MAX_RETRIES
      Rails.logger.warn "⚠️ Gemini API: タイムアウト (#{retries + 1}/#{MAX_RETRIES}) - #{e.message}"
      sleep(RETRY_DELAY * (retries + 1))
      call_gemini_api_with_retry(request_body, retries + 1)
    else
      Rails.logger.error "💥 Gemini API: 最大リトライ回数に到達"
      { success: false, error: "API timeout after #{MAX_RETRIES} retries" }
    end
  rescue StandardError => e
    Rails.logger.error "💥 Gemini API: 予期しないエラー - #{e.message}"
    { success: false, error: e.message }
  end

  def call_gemini_api(request_body)
    uri = URI("#{GEMINI_API_URL}?key=#{@api_key}")

    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    http.open_timeout = TIMEOUT
    http.read_timeout = TIMEOUT
    http.read_timeout = 30

    request = Net::HTTP::Post.new(uri)
    request["Content-Type"] = "application/json"
    request.body = request_body.to_json

    response = http.request(request)

    if response.code == "200"
      {
        success: true,
        data: JSON.parse(response.body)
      }
    else
      {
        success: false,
        error: "HTTP #{response.code}: #{response.body}"
      }
    end
  rescue => e
    {
      success: false,
      error: e.message
    }
  end

  def extract_hint_from_response(response_data)
    candidates = response_data.dig("candidates")
    return generate_fallback_hint({}) unless candidates&.any?

    content = candidates.first.dig("content", "parts", 0, "text")
    return generate_fallback_hint({}) unless content

    # 生成されたテキストをクリーンアップ
    hint = content.strip.gsub(/\n+/, " ").slice(0, 100)
    hint.empty? ? generate_fallback_hint({}) : hint
  end

  def generate_fallback_hint(sensor_data)
    fallback_hints = [
      "🔮 神秘的な何かがこの空間に隠れています",
      "⭐ 魔法の気配が周囲に漂っています",
      "🗝️ 古い秘密がこの場所で待っています",
      "💎 貴重な何かが近くに眠っています",
      "🌟 光る宝物の存在を感じます"
    ]

    if sensor_data.is_a?(Hash) && sensor_data["temperature"]
      temp = sensor_data["temperature"].to_f
      if temp > 25
        "🔥 暖かい場所に何かが潜んでいます"
      elsif temp < 20
        "❄️ 冷たい空気の中に秘密があります"
      else
        fallback_hints.sample
      end
    else
      fallback_hints.sample
    end
  end
end
