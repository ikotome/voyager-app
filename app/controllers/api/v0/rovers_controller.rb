class Api::V0::RoversController < ApplicationController
  # CSRF保護をスキップ（API用）
  skip_before_action :verify_authenticity_token, only: [:post]

  def post
    # Curiosity/WebAPI仕様に基づくフォームデータを受け取る
    rover_data = {
      id: params[:id],
      uptime: params[:uptime]&.to_i,
      batteryLevel: params[:batteryLevel]&.to_f,
      voltage: params[:voltage]&.to_f,
      isCharging: params[:isCharging] == 'true',
      temperature: params[:temperature]&.to_f,
      pressure: params[:pressure]&.to_f,
      humidity: params[:humidity]&.to_f,
      distance: params[:distance]&.to_f,
      isCatching: params[:isCatching] == 'true',
      ledBrightness: params[:ledBrightness]&.to_i,
      direction: params[:direction],
      motorFrontLeft: params[:motorFrontLeft]&.to_i,
      motorBackLeft: params[:motorBackLeft]&.to_i,
      motorFrontRight: params[:motorFrontRight]&.to_i,
      motorBackRight: params[:motorBackRight]&.to_i,
      image: params[:image], # .jpg画像ファイル
      timestamp: Time.current,
      status: 'received'
    }

    # ログに記録（開発用）
    Rails.logger.info "🤖 Curiosity Rover Data Received: #{rover_data.except(:image)}"
    
    # 🔮 Gemini API でヒント生成（バックグラウンド処理）
    if should_generate_hint?(rover_data)
      generate_hint_async(rover_data)
    end
    
    # 画像ファイルの情報をログ出力
    if params[:image].present?
      Rails.logger.info "📸 Image received: #{params[:image].original_filename} (#{params[:image].size} bytes)"
    end

    # Curiosity/WebAPI準拠のJSONレスポンス
    render json: {
      status: 'success',
      message: 'Rover data received successfully',
      data: {
        rover_id: rover_data[:id],
        received_at: rover_data[:timestamp],
        direction: rover_data[:direction],
        battery_level: rover_data[:batteryLevel],
        distance: rover_data[:distance]
      },
      api_version: 'v0.1.0'
    }
  rescue => e
    Rails.logger.error "❌ Rover API Error: #{e.message}"
    Rails.logger.error e.backtrace.join("\n")
    
    render json: {
      status: 'error',
      message: 'Failed to process rover data',
      error: e.message,
      api_version: 'v0.1.0'
    }, status: 500
  end

  private

  # ヒント生成が必要かどうかを判定
  def should_generate_hint?(rover_data)
    # 以下の条件でヒント生成を実行
    # 1. 画像データがある
    # 2. 距離データが一定範囲内（興味深い場所）
    # 3. 最後のヒント生成から十分時間が経過
    
    has_image = rover_data[:image].present?
    interesting_distance = rover_data[:distance] && rover_data[:distance] < 150 # 150cm以内
    last_hint_old = Hint.where('created_at > ?', 30.seconds.ago).empty? # 30秒以内にヒントなし
    
    result = has_image || (interesting_distance && last_hint_old)
    
    Rails.logger.info "🔍 ヒント生成判定: 画像=#{has_image}, 距離=#{interesting_distance}, 時間=#{last_hint_old} => #{result}"
    
    result
  end

  # ヒント生成を非同期で実行
  def generate_hint_async(rover_data)
    Rails.logger.info "🚀 ヒント生成開始: #{rover_data[:direction]}"
    
    Thread.new do
      begin
        service = GeminiHintService.new
        result = service.generate_hint(rover_data[:image], rover_data.except(:image, :timestamp, :status))
        
        if result[:success]
          hint = Hint.create!(
            content: result[:hint],
            sensor_data: rover_data.except(:image, :timestamp, :status),
            image_url: save_image_if_present(rover_data[:image]),
            gemini_response: result[:raw_response].to_json
          )
          
          Rails.logger.info "✅ ヒント保存完了: ID=#{hint.id}, 内容='#{hint.content}'"
          
          # ActionCable でリアルタイム配信
          broadcast_new_hint(hint)
        else
          Rails.logger.error "❌ ヒント生成失敗: #{result[:error]}"
        end
      rescue => e
        Rails.logger.error "💥 ヒント生成エラー: #{e.message}"
        Rails.logger.error e.backtrace.join("\n")
      end
    end
  end

  # 画像がある場合は保存してURLを返す
  def save_image_if_present(image_data)
    return nil unless image_data.present?
    
    # 簡単な実装: ファイル名を生成
    timestamp = Time.current.strftime("%Y%m%d_%H%M%S")
    filename = "rover_image_#{timestamp}.jpg"
    
    # 実際の実装では、Active Storageやクラウドストレージを使用
    # ここでは簡易的にファイル名のみ保存
    filename
  rescue => e
    Rails.logger.error "📸 画像保存エラー: #{e.message}"
    nil
  end

  # 新しいヒントをリアルタイム配信
  def broadcast_new_hint(hint)
    ActionCable.server.broadcast('hint_channel', {
      type: 'new_hint',
      hint: {
        id: hint.id,
        content: hint.content,
        sensor_summary: hint.sensor_summary,
        created_at: hint.created_at_japanese
      },
      timestamp: Time.current.iso8601
    })
  rescue => e
    Rails.logger.error "📡 ヒント配信エラー: #{e.message}"
  end
end
