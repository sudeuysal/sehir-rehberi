# Şehir Rehberi API — Render / herhangi bir Docker sunucusu için.
FROM dart:stable

WORKDIR /app

# Önce bağımlılıklar (önbellek için ayrı katman).
COPY pubspec.* ./
RUN dart pub get

COPY . .
RUN dart pub get --offline

# Testler hem API'yi doğrular hem de SQLite'ı (build hook) derleme sırasında
# hazırlar; böylece sunucu ilk istekte beklemez.
RUN dart test

# Render PORT değişkenini kendisi verir; veritabanı konteyner içinde tutulur.
ENV DB_PATH=/app/data/data.db
RUN mkdir -p /app/data

EXPOSE 8080
CMD ["dart", "run", "bin/server.dart"]
