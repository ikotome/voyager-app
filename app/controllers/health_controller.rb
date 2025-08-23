class HealthController < ApplicationController
  # ヘルスチェックエンドポイント（本番監視用）
  def index
    checks = {
      database: check_database,
      gemini_api: check_gemini_api,
      memory: check_memory,
      storage: check_storage
    }
    
    all_healthy = checks.values.all? { |check| check[:status] == 'ok' }
    status_code = all_healthy ? 200 : 503
    
    render json: {
      status: all_healthy ? 'healthy' : 'unhealthy',
      timestamp: Time.current.iso8601,
      checks: checks,
      version: Rails.application.class.module_parent_name
    }, status: status_code
  end
  
  # 簡易ヘルスチェック（ロードバランサー用）
  def simple
    render json: { status: 'ok', timestamp: Time.current.iso8601 }
  end
  
  private
  
  def check_database
    start_time = Time.current
    Hint.connection.execute('SELECT 1')
    response_time = ((Time.current - start_time) * 1000).round(2)
    
    {
      status: 'ok',
      response_time_ms: response_time,
      last_hint_count: Hint.count
    }
  rescue => e
    {
      status: 'error',
      error: e.message
    }
  end
  
  def check_gemini_api
    return { status: 'warning', message: 'API key not configured' } unless ENV['GEMINI_API_KEY']
    
    {
      status: 'ok',
      api_key_present: true,
      recent_success_rate: Hint.where('created_at >= ?', 1.hour.ago).success_rate.round(2)
    }
  rescue => e
    {
      status: 'error',
      error: e.message
    }
  end
  
  def check_memory
    if defined?(GC)
      {
        status: 'ok',
        ruby_version: RUBY_VERSION,
        gc_stats: GC.stat.slice(:count, :heap_allocated_pages, :total_allocated_objects)
      }
    else
      { status: 'unknown', message: 'GC stats not available' }
    end
  end
  
  def check_storage
    storage_path = Rails.root.join('tmp')
    stat = File.stat(storage_path)
    
    {
      status: 'ok',
      tmp_directory_exists: File.directory?(storage_path),
      writable: File.writable?(storage_path)
    }
  rescue => e
    {
      status: 'error', 
      error: e.message
    }
  end
end
