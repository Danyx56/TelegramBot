require 'telegram/bot'
require 'httparty'
require 'json'
require 'uri'

# Токени
BOT_TOKEN = 'YOUR_BOT_TOKEN'
WEATHER_API_KEY = 'YOUR_OPENWEATHER_API_KEY'

# Вибір смайлика за кодом погоди
def weather_emoji(weather_id)
  case weather_id
  when 200..232 then "⛈"  # гроза
  when 300..321 then "🌦"  # мряка
  when 500..531 then "🌧"  # дощ
  when 600..622 then "❄️"  # сніг
  when 701..781 then "🌫"  # туман
  when 800      then "☀️"  # ясно
  when 801..804 then "☁️"  # хмарно
  else "🌍"
  end
end

def get_weather(city)
  encoded_city = URI.encode_www_form_component(city)

  url = "https://api.openweathermap.org/data/2.5/weather?q=#{encoded_city}&appid=#{WEATHER_API_KEY}&units=metric&lang=ua"
  response = HTTParty.get(url)
  data = JSON.parse(response.body)

  if data["cod"] == 200
    temp  = data["main"]["temp"]
    desc  = data["weather"][0]["description"]
    wid   = data["weather"][0]["id"]
    emoji = weather_emoji(wid)

    return <<~MSG
      *Погода у місті #{city.capitalize}:*
      Температура: *#{temp}°C*
      Опис: _#{desc}_ #{emoji}
    MSG
  else
    return "⚠️ Не вдалося знайти місто \"#{city}\". Перевірте назву."
  end
end

def btn(text)
  Telegram::Bot::Types::KeyboardButton.new(text: text)
end

def main_menu
  Telegram::Bot::Types::ReplyKeyboardMarkup.new(
    keyboard: [
      [btn("Допомога ❓")]
    ],
    resize_keyboard: true
  )
end

Telegram::Bot::Client.run(BOT_TOKEN) do |bot|
  puts "✔ Бота успішно запущено! Очікування повідомлень..."

  bot.listen do |message|
    case message.text
    when '/start'
      bot.api.send_message(
        chat_id: message.chat.id,
        text: "Привіт, #{message.from.first_name}! Напиши назву міста.",
        reply_markup: main_menu
      )

    when "Допомога ❓"
      bot.api.send_message(
        chat_id: message.chat.id,
        text: "Напиши місто, а я покажу температуру та опис погоди 😉",
        reply_markup: main_menu
      )

    else
      city = message.text.strip
      weather = get_weather(city)

      bot.api.send_message(
        chat_id: message.chat.id,
        text: weather,
        parse_mode: "Markdown"
      )
    end
  end
end