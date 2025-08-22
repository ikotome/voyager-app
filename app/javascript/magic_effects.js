// ミミック宝探し - 魔法効果とインタラクション
document.addEventListener('DOMContentLoaded', () => {
  // ActionCable接続の設定
  const cable = ActionCable.createConsumer('/cable');
  
  const mimicChannel = cable.subscriptions.create('MimicChannel', {
    connected() {
      console.log('魔法回路が接続されました');
      updateConnectionStatus(true);
    },
    
    disconnected() {
      console.log('魔法回路が切断されました');
      updateConnectionStatus(false);
    },
    
    received(data) {
      console.log('魔法コマンドを受信:', data);
      handleMimicCommand(data.command);
    }
  });

  // 接続状態の更新
  function updateConnectionStatus(connected) {
    const statusElements = document.querySelectorAll('.connection-rune .rune-symbol');
    statusElements.forEach(element => {
      if (connected) {
        element.classList.add('glow-green');
        element.classList.remove('bg-red-400');
        element.classList.add('bg-emerald-400');
      } else {
        element.classList.remove('glow-green');
        element.classList.remove('bg-emerald-400');
        element.classList.add('bg-red-400');
      }
    });
  }

  // ミミックコマンドの処理
  function handleMimicCommand(command) {
    console.log(`ミミックが${command}の指示を受信しました`);
    
    // 視覚的フィードバック（必要に応じて追加）
    if (command === 'stop') {
      showMagicEffect('停止', 'red');
    } else {
      showMagicEffect(`移動: ${command}`, 'blue');
    }
  }

  // 魔法効果の表示
  function showMagicEffect(message, color = 'blue') {
    const effect = document.createElement('div');
    effect.className = `magic-effect fixed top-4 right-4 p-3 rounded-lg shadow-lg z-50 bg-${color}-600 text-white`;
    effect.textContent = message;
    effect.style.transform = 'translateX(100%)';
    effect.style.transition = 'all 0.3s ease';
    
    document.body.appendChild(effect);
    
    setTimeout(() => {
      effect.style.transform = 'translateX(0)';
    }, 10);
    
    setTimeout(() => {
      effect.style.transform = 'translateX(100%)';
      setTimeout(() => {
        document.body.removeChild(effect);
      }, 300);
    }, 2000);
  }

  // バッテリーレベルの動的更新（シミュレーション）
  function updateBatteryLevel() {
    const batteryElements = document.querySelectorAll('.battery-fill');
    const currentLevel = Math.max(20, Math.floor(Math.random() * 100));
    
    batteryElements.forEach(element => {
      element.style.width = `${currentLevel}%`;
      
      // バッテリーレベルに応じて色を変更
      if (currentLevel > 50) {
        element.className = 'battery-fill bg-gradient-to-r from-amber-400 to-amber-500 h-full rounded-full transition-all duration-500';
      } else if (currentLevel > 20) {
        element.className = 'battery-fill bg-gradient-to-r from-yellow-400 to-orange-500 h-full rounded-full transition-all duration-500';
      } else {
        element.className = 'battery-fill bg-gradient-to-r from-red-400 to-red-600 h-full rounded-full transition-all duration-500';
      }
    });
    
    // バッテリーパーセンテージの更新
    const batteryTexts = document.querySelectorAll('.battery-rune span:last-child');
    batteryTexts.forEach(text => {
      text.textContent = `${currentLevel}%`;
    });
  }

  // 30秒ごとにバッテリーレベルを更新（デモ用）
  setInterval(updateBatteryLevel, 30000);

  // ページ固有の初期化
  const currentPath = window.location.pathname;
  
  if (currentPath.includes('controller')) {
    initializeControllerPage();
  } else if (currentPath.includes('explorer')) {
    initializeExplorerPage();
  } else if (currentPath.includes('status')) {
    initializeStatusPage();
  }
});

// コントローラーページの初期化
function initializeControllerPage() {
  console.log('制御台画面を初期化中...');
  
  // コントロールボタンの設定は既にcontroller.html.erbに記載済み
  // 追加の魔法効果があればここに記述
}

// 探索者ページの初期化
function initializeExplorerPage() {
  console.log('探索者画面を初期化中...');
  
  // 炙り出し効果の設定は既にexplorer.html.erbに記載済み
  // 追加の魔法効果があればここに記述
}

// ステータスページの初期化
function initializeStatusPage() {
  console.log('状態確認画面を初期化中...');
  
  // リアルタイムでステータスを更新
  setInterval(() => {
    updateSystemStatus();
  }, 5000);
}

// システムステータスの更新
function updateSystemStatus() {
  const currentTime = new Date().toLocaleTimeString('ja-JP', { 
    hour: '2-digit', 
    minute: '2-digit' 
  });
  
  const lastActivityElements = document.querySelectorAll('.status-detail:contains("最終検知")');
  lastActivityElements.forEach(element => {
    if (element.textContent.includes('最終検知')) {
      element.textContent = `最終検知: ${currentTime}`;
    }
  });
}
