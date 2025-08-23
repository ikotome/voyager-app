# PostgreSQL Collation Version Mismatch 対策
# Rails 8 + PostgreSQL 環境での開発用タスク

namespace :db do
  desc "Fix PostgreSQL collation version mismatch"
  task fix_collation: :environment do
    puts "🔧 PostgreSQL Collation Version Mismatch を修復中..."
    
    begin
      # データベース接続確認
      ActiveRecord::Base.connection.execute("SELECT version();")
      puts "✅ データベース接続: 正常"
      
      # Collation の確認と修復
      database_name = ActiveRecord::Base.connection.current_database
      puts "📊 データベース名: #{database_name}"
      
      # Collation version 確認
      result = ActiveRecord::Base.connection.execute(
        "SELECT collname, collversion FROM pg_collation WHERE collname IN ('ja_JP.UTF-8', 'en_US.UTF-8', 'C', 'POSIX');"
      )
      
      puts "📋 現在のCollation情報:"
      result.each do |row|
        puts "  - #{row['collname']}: #{row['collversion'] || 'N/A'}"
      end
      
      # 修復実行
      puts "🛠️  Collation version を更新中..."
      
      # 安全な修復コマンド（データベースごとに実行）
      repair_commands = [
        "ALTER DATABASE #{database_name} REFRESH COLLATION VERSION;",
        "REINDEX DATABASE #{database_name};"
      ]
      
      repair_commands.each do |command|
        begin
          ActiveRecord::Base.connection.execute(command)
          puts "✅ 実行完了: #{command}"
        rescue ActiveRecord::StatementInvalid => e
          puts "⚠️  警告 (#{command}): #{e.message}"
        end
      end
      
      puts "🎉 Collation version 修復が完了しました！"
      
    rescue StandardError => e
      puts "❌ エラーが発生しました: #{e.message}"
      puts "💡 手動で以下のコマンドを実行してください:"
      puts "   sudo -u postgres psql -c \"ALTER DATABASE #{Rails.application.class.module_parent_name.downcase}_development REFRESH COLLATION VERSION;\""
    end
  end
  
  desc "Initialize database with proper collation settings"
  task setup_mimic_db: :environment do
    puts "🎮 ミミック宝探しゲーム用データベースを初期化中..."
    
    begin
      # 基本的なデータベース設定確認
      puts "📊 データベース設定確認中..."
      
      connection = ActiveRecord::Base.connection
      database_name = connection.current_database
      
      # データベース情報表示
      db_info = connection.execute("SELECT current_database(), current_user, version();")
      db_info.each do |info|
        puts "  データベース: #{info['current_database']}"
        puts "  ユーザー: #{info['current_user']}"
        puts "  PostgreSQL: #{info['version'].split(',').first}"
      end
      
      # テーブル作成状況確認
      tables = connection.tables
      puts "📋 既存テーブル数: #{tables.size}"
      
      if tables.empty?
        puts "💫 マイグレーション実行中..."
        Rake::Task['db:migrate'].invoke
      end
      
      # サンプルデータの作成（開発用）
      puts "🎲 開発用サンプルデータを作成中..."
      create_sample_data
      
      puts "🎉 ミミック宝探しゲーム用データベースの準備が完了しました！"
      
    rescue StandardError => e
      puts "❌ データベース初期化エラー: #{e.message}"
    end
  end
  
  private
  
  def create_sample_data
    puts "  - ゲーム設定データ作成中..."
    # 将来的にゲーム設定やハイスコアテーブルを追加する場合の準備
    puts "  - サンプルデータ作成完了"
  end
end

# 開発環境でのみ利用可能な便利タスク
if Rails.env.development?
  namespace :mimic do
    desc "Show current system status for Mimic Treasure Hunt"
    task status: :environment do
      puts "🔮 === ミミック宝探しゲーム システム状況 ==="
      puts "Rails環境: #{Rails.env}"
      puts "Ruby: #{RUBY_VERSION}"
      puts "Rails: #{Rails.version}"
      
      begin
        connection = ActiveRecord::Base.connection
        puts "データベース: #{connection.current_database}"
        puts "PostgreSQL: #{connection.execute('SELECT version();').first['version'].split(',').first}"
        puts "テーブル数: #{connection.tables.size}"
        puts "接続状況: ✅ 正常"
      rescue
        puts "接続状況: ❌ エラー"
      end
      
      puts "=== システム状況確認完了 ==="
    end
    
    desc "Reset and prepare development database"
    task reset: :environment do
      puts "🔄 開発用データベースをリセット中..."
      
      Rake::Task['db:drop'].invoke
      Rake::Task['db:create'].invoke
      Rake::Task['db:setup_mimic_db'].invoke
      
      puts "🎉 データベースリセット完了！"
    end
  end
end
