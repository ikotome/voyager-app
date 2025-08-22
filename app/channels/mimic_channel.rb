class MimicChannel < ApplicationCable::Channel
  def subscribed
    stream_from "mimic_channel"
  end

  def unsubscribed
    # Any cleanup needed when channel is unsubscribed
  end

  def send_command(data)
    ActionCable.server.broadcast("mimic_channel", {
      command: data["command"],
      timestamp: Time.current.iso8601
    })
  end
end
