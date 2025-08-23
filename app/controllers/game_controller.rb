class GameController < ApplicationController
  # ミミック宝探しのヒント一覧
  TREASURE_HINTS = [
    "🔮 古代の魔法がこの部屋に宿っています",
    "📚 知識の宝庫の近くで待機中です", 
    "🪑 座って休む場所の足元にいます",
    "🌟 光が届かない静かな隅を探してください",
    "📦 四角い家具の陰に隠れています",
    "🌿 緑の植物の近くで息をひそめています",
    "🖼️ 壁に掛かった絵の下を調べてください",
    "🚪 扉から最も遠い場所にいます",
    "🕯️ 古いろうそくの匂いがする場所です",
    "⚡ 電気機器から離れた自然な場所に",
    "🌙 月明かりが差し込む窓際を探して",
    "🗝️ 鍵のような金属音が聞こえる場所"
  ].freeze

  def controller
    # ミミック制御画面 - ヒント管理
    @current_hint_count = session[:hint_count] || 1
    @hints = TREASURE_HINTS.first(@current_hint_count)
    
    # 初期ヒントを1つ設定
    if session[:hint_count].nil?
      session[:hint_count] = 1
    end
    
    render :controller
  end
  
  def add_hint
    # 実際のAIヒント生成機能
    begin
      # リクエストパラメータから現在の状況を取得
      current_location = params[:current_location] || "エリア2"
      previous_hints = params[:previous_hints] || "光が届かない場所,緑の植物"
      
      # Gemini APIを使ってヒント生成
      service = GeminiHintService.new
      
      # ゲーム用のセンサーデータを作成
      sensor_data = {
        current_location: current_location,
        previous_hints: previous_hints,
        exploration_area: "Zone #{rand(1..8)}",
        mimic_probability: "#{rand(60..95)}%",
        time: Time.current.strftime("%H:%M:%S")
      }
      
      Rails.logger.info "🎮 AIヒント生成開始: #{sensor_data}"
      
      # 実際のヒント生成（画像なしでもテキストベースで生成）
      result = service.generate_hint_from_game_data(sensor_data)
      
      if result[:success]
        # 生成されたヒントをデータベースに保存
        hint = Hint.create!(
          content: result[:hint],
          sensor_summary: "エリア: #{current_location}, 確率: #{sensor_data[:mimic_probability]}",
          success: true,
          api_response: result[:raw_response].to_json
        )
        
        Rails.logger.info "✅ AIヒント生成成功: #{hint.content}"
        
        render json: {
          status: 'success',
          hint: {
            id: hint.id,
            content: hint.content,
            sensor_summary: hint.sensor_summary,
            created_at: hint.created_at_japanese
          },
          message: 'AIローバーから新しいヒントを受信しました！'
        }
      else
        # AI生成失敗時はフォールバックヒントを使用
        session[:hint_count] = (session[:hint_count] || 1) + 1
        session[:hint_count] = [session[:hint_count], TREASURE_HINTS.length].min
        
        render json: {
          status: 'success',
          hint: {
            id: 0,
            content: TREASURE_HINTS[session[:hint_count] - 1],
            sensor_summary: "フォールバック: #{current_location}",
            created_at: Time.current.strftime("%m月%d日 %H:%M")
          },
          message: 'ローバー通信が不安定のため、予備ヒントを表示中'
        }
      end
      
    rescue => e
      Rails.logger.error "❌ ヒント生成エラー: #{e.message}"
      
      # エラー時のフォールバック
      render json: {
        status: 'error',
        message: "ヒント生成に失敗しました: #{e.message}",
        hint: {
          id: 0,
          content: "🤖 AIローバーと通信中です。しばらくお待ちください...",
          sensor_summary: "エラー状態",
          created_at: Time.current.strftime("%m月%d日 %H:%M")
        }
      }
    end
  end

  # 🔮 Geminiで生成された最新ヒントを取得
  def get_latest_hint
    latest_hint = Hint.latest_hint
    
    if latest_hint
      render json: {
        status: 'success',
        hint: {
          id: latest_hint.id,
          content: latest_hint.content,
          sensor_summary: latest_hint.sensor_summary,
          created_at: latest_hint.created_at_japanese
        }
      }
    else
      # フォールバックヒント
      render json: {
        status: 'success',
        hint: {
          id: 0,
          content: "🔮 ローバーが新しい情報を収集中です...",
          sensor_summary: "待機中",
          created_at: Time.current.strftime("%m月%d日 %H:%M")
        }
      }
    end
  rescue => e
    Rails.logger.error "ヒント取得エラー: #{e.message}"
    render json: {
      status: 'error',
      message: 'ヒントの取得に失敗しました'
    }, status: 500
  end

  def explorer
    # 探索者画面 - ミミックを探すためのヒント表示
    @hints = [
      "🔮 古代の魔法がこの部屋に宿っています",
      "📚 知識の宝庫の近くで待機中です", 
      "🪑 座って休む場所の足元にいます",
      "🌟 光が届かない静かな隅を探してください",
      "📦 四角い家具の陰に隠れています",
      "🌿 緑の植物の近くで息をひそめています",
      "🖼️ 壁に掛かった絵の下を調べてください",
      "🚪 扉から最も遠い場所にいます"
    ].sample(3) # ランダムに3つのヒントを表示
    
    @current_time = Time.current.strftime("%H:%M:%S")
    @search_area = rand(1..8) # 探索エリア番号
    @mimic_probability = rand(10..90) # ミミック発見確率
    
    render :explorer
  end

  def status
    # 基本的なステータス情報のみ
    render :status
  end

  # APIテスト用のエンドポイント（開発用）
  def send_command
    begin
      command = params[:command] || 'unknown'
      
      # モックセンサーデータ生成
      mock_sensor_data = generate_mock_sensor_data(command)
      
      # 実際のAPI（rovers#post）に送信
      api_response = send_to_rover_api(command, mock_sensor_data)
      
      # ActionCable経由でリアルタイム配信
      ActionCable.server.broadcast('mimic_channel', {
        type: 'command_sent',
        command: command,
        sensor_data: mock_sensor_data,
        api_response: api_response,
        timestamp: Time.current.iso8601
      })
      
      render json: {
        success: true,
        message: "指令「#{command}」を送信しました",
        sensor_data: mock_sensor_data,
        api_response: api_response
      }
      
    rescue StandardError => e
      Rails.logger.error "コマンド送信エラー: #{e.message}"
      render json: {
        success: false,
        message: "コマンド送信に失敗しました: #{e.message}"
      }, status: 500
    end
  end

  private

  def send_to_rover_api(command, sensor_data)
    # 実際のRover APIに送信
    require 'net/http'
    require 'uri'
    
    begin
      uri = URI.parse("#{request.base_url}/api/v0/post")
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = uri.scheme == 'https'
      
      req = Net::HTTP::Post.new(uri.path)
      req['Content-Type'] = 'application/x-www-form-urlencoded'
      req.set_form_data({
        direction: command,
        temperature: sensor_data[:temperature],
        humidity: sensor_data[:humidity],
        battery: sensor_data[:batteryLevel],
        distance: sensor_data[:distance]
      })
      
      response = http.request(req)
      JSON.parse(response.body)
    rescue => e
      Rails.logger.error "API送信エラー: #{e.message}"
      { status: 'error', message: e.message }
    end
  end

  def generate_mock_sensor_data(direction)
    {
      id: 'mimic-rover-001',
      direction: direction,
      batteryLevel: rand(70..95),
      voltage: (rand(330..420) / 100.0).round(2),
      isCharging: [true, false].sample,
      temperature: rand(18..28),
      pressure: rand(980..1030),
      humidity: rand(35..75),
      distance: rand(5..250),
      isCatching: direction == 'stop' ? false : [true, false].sample,
      ledBrightness: rand(20..100),
      motorFrontLeft: calculate_motor_speed(direction, :front_left),
      motorBackLeft: calculate_motor_speed(direction, :back_left),
      motorFrontRight: calculate_motor_speed(direction, :front_right),
      motorBackRight: calculate_motor_speed(direction, :back_right),
      uptime: rand(3600..86400)
    }
  end

  def calculate_motor_speed(direction, motor)
    case direction.to_s.downcase
    when 'north'
      100
    when 'south'
      -100
    when 'east'
      motor.to_s.include?('left') ? 100 : -100
    when 'west'
      motor.to_s.include?('right') ? 100 : -100
    when 'northeast'
      motor.to_s.include?('left') ? 100 : (motor.to_s.include?('front') ? 100 : 50)
    when 'northwest'
      motor.to_s.include?('right') ? 100 : (motor.to_s.include?('front') ? 100 : 50)
    when 'southeast'
      motor.to_s.include?('left') ? -100 : (motor.to_s.include?('back') ? -100 : -50)
    when 'southwest'
      motor.to_s.include?('right') ? -100 : (motor.to_s.include?('back') ? -100 : -50)
    when 'stop'
      0
    else
      rand(-50..50)
    end
  end

  def simulate_api_call(command, sensor_data)
    # 開発用のAPI呼び出しシミュレーション
    {
      status: 'ok',
      received_at: Time.current.iso8601,
      command: command,
      processing_time_ms: rand(50..200)
    }
  end
end
