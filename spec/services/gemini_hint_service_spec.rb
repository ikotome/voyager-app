require 'rails_helper'

RSpec.describe GeminiHintService, type: :service do
  let(:service) { described_class.new }
  let(:sensor_data) { { temperature: 23.5, humidity: 45.2, distance: 150 } }
  let(:image_data) { "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8/5+hHgAHggJ/PchI7wAAAABJRU5ErkJggg==" }

  describe '#initialize' do
    context 'when API key is present' do
      before { allow(ENV).to receive(:[]).with('GEMINI_API_KEY').and_return('test_api_key') }

      it 'initializes successfully' do
        expect { service }.not_to raise_error
      end
    end

    context 'when API key is missing' do
      before { allow(ENV).to receive(:[]).with('GEMINI_API_KEY').and_return(nil) }

      it 'raises an error' do
        expect { service }.to raise_error('Gemini API key not found')
      end
    end
  end

  describe '#generate_hint' do
    before { allow(ENV).to receive(:[]).with('GEMINI_API_KEY').and_return('test_api_key') }

    context 'when API call is successful' do
      let(:successful_response) do
        {
          candidates: [ {
            content: {
              parts: [ { text: "🔍 温度が適温です。湿度も良好。距離センサーが反応中..." } ]
            }
          } ]
        }
      end

      before do
        stub_request(:post, /generativelanguage\.googleapis\.com/)
          .to_return(status: 200, body: successful_response.to_json, headers: { 'Content-Type' => 'application/json' })
      end

      it 'returns a successful response with hint' do
        result = service.generate_hint(image_data, sensor_data)

        expect(result[:success]).to be true
        expect(result[:hint]).to include('温度が適温')
        expect(result[:raw_response]).to be_present
      end

      it 'logs the process' do
        expect(Rails.logger).to receive(:info).with(/ヒント生成開始/)
        expect(Rails.logger).to receive(:info).with(/ヒント生成成功/)

        service.generate_hint(image_data, sensor_data)
      end
    end

    context 'when API call fails' do
      before do
        stub_request(:post, /generativelanguage\.googleapis\.com/)
          .to_return(status: 500, body: '{"error": "Internal Server Error"}')
      end

      it 'returns a fallback hint' do
        result = service.generate_hint(image_data, sensor_data)

        expect(result[:success]).to be false
        expect(result[:hint]).to include('センサーデータを分析中')
        expect(result[:error]).to be_present
      end

      it 'logs the error' do
        expect(Rails.logger).to receive(:error).with(/ヒント生成失敗/)

        service.generate_hint(image_data, sensor_data)
      end
    end

    context 'with retry functionality' do
      before do
        stub_request(:post, /generativelanguage\.googleapis\.com/)
          .to_timeout.times(2)
          .then.to_return(status: 200, body: { candidates: [ { content: { parts: [ { text: "リトライ成功" } ] } } ] }.to_json)
      end

      it 'retries on timeout and succeeds' do
        result = service.generate_hint(image_data, sensor_data)

        expect(result[:success]).to be true
        expect(result[:hint]).to eq('リトライ成功')
      end
    end
  end

  describe '#build_prompt' do
    it 'creates a proper prompt with sensor data' do
      prompt = service.send(:build_prompt, sensor_data)

      expect(prompt).to include('温度: 23.5°C')
      expect(prompt).to include('湿度: 45.2%')
      expect(prompt).to include('距離: 150cm')
      expect(prompt).to include('宝探しゲーム')
    end
  end

  describe '#generate_fallback_hint' do
    it 'generates contextual fallback hints' do
      hint = service.send(:generate_fallback_hint, sensor_data)

      expect(hint).to include('23.5°C')
      expect(hint).to include('45.2%')
      expect(hint).to be_a(String)
      expect(hint.length).to be > 10
    end
  end
end
