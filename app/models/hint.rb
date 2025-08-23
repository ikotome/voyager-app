class Hint < ApplicationRecord
  # バリデーション（本番レベル）
  validates :content, presence: true, length: { maximum: 500, minimum: 10 }
  validates :sensor_data, presence: true
  validates :gemini_response, presence: true
  validates :image_url, format: { with: URI::DEFAULT_PARSER.make_regexp(%w[http https]), message: "有効なURLを入力してください" }, allow_blank: true

  # JSONフィールドのバリデーション
  validate :valid_sensor_data_format
  validate :valid_gemini_response_format

  # スコープ
  scope :latest_first, -> { order(created_at: :desc) }
  scope :recent, -> { where("created_at >= ?", 1.hour.ago) }
  scope :successful, -> { where("gemini_response IS NOT NULL AND gemini_response != ''") }
  scope :with_images, -> { where.not(image_url: [ nil, "" ]) }

  # 最新のヒントを取得（キャッシュ付き）
  def self.latest_hint
    Rails.cache.fetch("latest_hint", expires_in: 5.minutes) do
      latest_first.first
    end
  end

  # パフォーマンス統計
  def self.success_rate
    total = count
    return 0 if total.zero?

    successful.count.to_f / total * 100
  end

  # センサーデータから要約を生成
  def sensor_summary
    return "データなし" unless sensor_data.present?

    data = sensor_data.is_a?(String) ? JSON.parse(sensor_data) : sensor_data
    summary_parts = []

    summary_parts << "🔋#{data['batteryLevel']}%" if data["batteryLevel"]
    summary_parts << "🌡️#{data['temperature']}°C" if data["temperature"]
    summary_parts << "💧#{data['humidity']}%" if data["humidity"]
    summary_parts << "📏#{data['distance']}cm" if data["distance"]
    summary_parts << "📍#{data['direction']}" if data["direction"]

    summary_parts.join(" | ")
  rescue JSON::ParserError
    "データ解析エラー"
  end

  # ヒントの生成時刻を日本語表示
  def created_at_japanese
    created_at.strftime("%m月%d日 %H:%M")
  end

  private

  # センサーデータのフォーマット検証
  def valid_sensor_data_format
    return unless sensor_data.present?

    begin
      data = sensor_data.is_a?(String) ? JSON.parse(sensor_data) : sensor_data
      unless data.is_a?(Hash)
        errors.add(:sensor_data, "有効なJSONオブジェクトである必要があります")
      end
    rescue JSON::ParserError
      errors.add(:sensor_data, "有効なJSON形式である必要があります")
    end
  end

  # Geminiレスポンスのフォーマット検証
  def valid_gemini_response_format
    return unless gemini_response.present?

    begin
      data = gemini_response.is_a?(String) ? JSON.parse(gemini_response) : gemini_response
      unless data.is_a?(Hash)
        errors.add(:gemini_response, "有効なJSONオブジェクトである必要があります")
      end
    rescue JSON::ParserError
      errors.add(:gemini_response, "有効なJSON形式である必要があります")
    end
  end
end
