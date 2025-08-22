// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import "@hotwired/turbo-rails"
import "controllers"
import "magic_effects"
import "@rails/actioncable"

// ActionCableをグローバルに設定
window.ActionCable = ActionCable;
