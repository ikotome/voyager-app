class GameController < ApplicationController
  def controller
    # Logic for the Hider's controller screen
    @battery_level = 85  # シミュレーション用の値
    @connection_status = 'connected'
    render :controller
  end

  def explorer
    # Logic for the Finder's explorer screen
    @hints = [
      "私は部屋の隅で静かに待っています",
      "木でできた家具の近くにいます",
      "本がたくさんある場所を探してください",
      "読書をする人の足元に隠れています",
      "引き出しがある家具の下です"
    ]
    render :explorer
  end

  def status
    # Logic for the diagnostics status screen
    @battery_level = 85
    @connection_status = 'connected'
    @sensor_status = 'active'
    @last_activity = Time.current.strftime("%H:%M")
    render :status
  end

  def send_command
    # ActionCable経由でコマンドを送信
    command = params[:command]
    ActionCable.server.broadcast('mimic_channel', { command: command })
    head :ok
  end
end
