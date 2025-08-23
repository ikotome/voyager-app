namespace :mimic do
  desc "Start the complete mimic treasure hunt game"
  task start: :environment do
    puts "🎮 ミミック宝探しゲームを開始します..."
    puts "=" * 50
    
    # システムチェック
    puts "📋 システムチェック中..."
    Rake::Task["mimic:database:check"].invoke
    
    # データベースの準備
    puts "\n🗄️ データベースを準備中..."
    Rake::Task["db:create"].invoke
    Rake::Task["db:migrate"].invoke
    Rake::Task["db:seed"].invoke
    
    # ActionCableの確認
    puts "\n📡 ActionCableシステムをチェック中..."
    check_action_cable
    
    # アセットの準備
    puts "\n🎨 アセットを準備中..."
    Rake::Task["assets:precompile"].invoke if Rails.env.production?
    
    puts "\n✅ ゲームシステムの準備が完了しました！"
    puts "🌐 ゲームにアクセス: http://localhost:3000/game/controller"
    puts "=" * 50
  end

  desc "Show current game status"
  task status: :environment do
    puts "📊 ミミック宝探しゲーム ステータス"
    puts "=" * 50
    
    # 環境情報
    puts "🌍 環境: #{Rails.env}"
    puts "🚀 Rails: #{Rails.version}"
    puts "💎 Ruby: #{RUBY_VERSION}"
    
    # データベース接続確認
    begin
      ActiveRecord::Base.connection.execute("SELECT 1")
      puts "✅ データベース: 接続OK"
    rescue => e
      puts "❌ データベース: 接続エラー - #{e.message}"
    end
    
    # ActionCable確認
    puts "📡 ActionCable: #{check_action_cable_status}"
    
    # ルート確認
    routes_count = Rails.application.routes.routes.count
    puts "🛤️ ルート: #{routes_count}個定義済み"
    
    # ファイル存在確認
    key_files = [
      'app/controllers/game_controller.rb',
      'app/controllers/api/v0/rovers_controller.rb',
      'app/views/game/controller.html.erb',
      'app/channels/application_cable/channel.rb',
      'app/channels/application_cable/connection.rb'
    ]
    
    puts "\n📁 重要ファイル:"
    key_files.each do |file|
      exists = File.exist?(Rails.root.join(file))
      puts "#{exists ? '✅' : '❌'} #{file}"
    end
    
    puts "=" * 50
  end

  desc "Generate mock mimic data for testing"
  task generate_data: :environment do
    puts "🎲 モックデータを生成中..."
    
    # ランダムなゲームデータを生成
    data = {
      battery_level: rand(20..100),
      temperature: rand(-5.0..35.0).round(1),
      humidity: rand(30..90),
      distance_front: rand(10..200),
      distance_left: rand(10..200),
      distance_right: rand(10..200),
      distance_back: rand(10..200),
      motion_detected: [true, false].sample,
      signal_strength: rand(40..100),
      connection_status: ['online', 'offline'].sample,
      uptime: "#{rand(1..72)}h #{rand(0..59)}m",
      cpu_usage: rand(10..80),
      memory_usage: rand(30..70),
      system_temp: rand(25..55),
      charge_time: "#{rand(1..8)}h #{rand(0..59)}m",
      remaining_time: "#{rand(2..12)}h #{rand(0..59)}m",
      last_motion_time: Time.current.strftime("%H:%M:%S")
    }
    
    puts "生成されたデータ:"
    data.each do |key, value|
      puts "  #{key}: #{value}"
    end
    
    # JSONファイルとして保存
    File.write(
      Rails.root.join('tmp', 'mock_game_data.json'),
      JSON.pretty_generate(data)
    )
    
    puts "✅ モックデータをtmp/mock_game_data.jsonに保存しました"
  end

  desc "Test API endpoints"
  task test_api: :environment do
    puts "🧪 APIエンドポイントをテスト中..."
    
    require 'net/http'
    require 'uri'
    
    # テスト用のFormDataを準備
    test_data = {
      'direction' => 'forward',
      'battery_level' => '85',
      'temperature' => '22.5',
      'humidity' => '65',
      'distance_front' => '150',
      'distance_left' => '120',
      'distance_right' => '180',
      'distance_back' => '200'
    }
    
    puts "📤 テストデータ: #{test_data.inspect}"
    
    # ローカルサーバーへのリクエスト（サーバーが起動している場合）
    begin
      uri = URI('http://localhost:3000/api/v0/post')
      http = Net::HTTP.new(uri.host, uri.port)
      http.read_timeout = 5
      
      request = Net::HTTP::Post.new(uri)
      request.set_form_data(test_data)
      
      response = http.request(request)
      puts "📨 レスポンス: #{response.code} #{response.message}"
      puts "📄 ボディ: #{response.body}"
      
    rescue => e
      puts "⚠️ APIテストをスキップ: #{e.message}"
      puts "   (サーバーが起動していない可能性があります)"
    end
  end

  desc "Show game URLs and endpoints"
  task urls: :environment do
    puts "🌐 ミミック宝探しゲーム URL一覧"
    puts "=" * 50
    
    base_url = "http://localhost:3000"
    
    game_routes = [
      { path: "/game/controller", description: "🎮 メイン制御装置" },
      { path: "/game/explorer", description: "🔍 ミミック探索システム" },
      { path: "/game/status", description: "📊 状態監視システム" },
      { path: "/api/v0/post", description: "📡 API エンドポイント (POST)" }
    ]
    
    game_routes.each do |route|
      puts "#{route[:description]}"
      puts "  #{base_url}#{route[:path]}"
      puts ""
    end
    
    puts "=" * 50
    puts "💡 ヒント:"
    puts "  • メイン制御装置から8方向の制御が可能です"
    puts "  • 探索システムでミミックのヒントが表示されます"
    puts "  • 状態監視で各種センサー情報を確認できます"
    puts "  • すべてのページはレスポンシブデザインです"
  end

  private

  def check_action_cable
    begin
      # ApplicationCable::Channelの存在確認
      if defined?(ApplicationCable::Channel)
        puts "✅ ApplicationCable::Channel: 利用可能"
      else
        puts "❌ ApplicationCable::Channel: 未定義"
      end
      
      # ApplicationCable::Connectionの存在確認
      if defined?(ApplicationCable::Connection)
        puts "✅ ApplicationCable::Connection: 利用可能"
      else
        puts "❌ ApplicationCable::Connection: 未定義"
      end
      
    rescue => e
      puts "❌ ActionCableエラー: #{e.message}"
    end
  end

  def check_action_cable_status
    begin
      ActionCable.server
      "利用可能"
    rescue => e
      "エラー: #{e.message}"
    end
  end
end
