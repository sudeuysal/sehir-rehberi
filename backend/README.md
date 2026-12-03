# Şehir Rehberi API (Backend)

Şehir Rehberi mobil uygulamasının arka-yüzü. Kullanıcıların önerdiği mekanları,
takma adları ve mekanlara verilen oyları saklar; önericilerin **güven puanını**
hesaplar.

- **Dil / çatı:** Dart + [shelf](https://pub.dev/packages/shelf) + shelf_router
- **Veritabanı:** SQLite (`sqlite3` paketi, tek dosya: `data.db`)
- **Kimlik doğrulama:** Takma adla kayıt → rastgele token (`Authorization: Bearer <token>`)

## Çalıştırma

```bash
cd backend
dart pub get
dart run bin/server.dart          # http://localhost:8080
dart test                         # API testleri
```

Ortam değişkenleri: `PORT` (varsayılan 8080), `DB_PATH` (varsayılan `data.db`).

Uygulama varsayılan olarak `http://localhost:8080` adresine bağlanır. Başka bir
adres için:

```bash
flutter build web --dart-define=API_URL=https://api-adresin.com
```

## Uç noktalar

| Yöntem | Yol | Giriş | Açıklama |
|---|---|---|---|
| GET | `/health` | – | Sunucu ayakta mı? |
| POST | `/users` | – | `{"nickname": "GezginSude"}` → `{id, nickname, token}` (ad alınmışsa 409) |
| GET | `/me` | ✔ | Kullanıcı bilgisi ve güven puanı |
| GET | `/places?cityId=istanbul` | isteğe bağlı | Şehirdeki kullanıcı önerileri (oy sayıları, öneren, güven) |
| POST | `/places` | ✔ | Mekan öner: `cityId, name, categoryId, subCategoryIds, lat, lng, address, note` |
| DELETE | `/places/{id}` | ✔ | Sadece ekleyen silebilir (aksi halde 403) |
| POST | `/places/{id}/vote` | ✔ | `{"value": 1}` beğendim, `-1` beğenmedim, `0` oyu geri al |

### Kurallar

- Her kullanıcı bir mekana **tek oy** verebilir (veritabanında `PRIMARY KEY (place_id, user_id)`).
- Kendi önerine oy veremezsin.
- **Güven puanı** = önericinin tüm mekanlarına gelen oylar:
  `yüzde = (olumlu + 2) / (toplam + 3)` → 3'ten az oyda *Yeni Önerici*,
  %85+ *Çok Güvenilir*, %65+ *Güvenilir*, altı *Az Güvenilir*.
  Uygulama sıralamada güvenilir önericilerin mekanlarını üste çıkarır.

## Veritabanı şeması

```
users  (id, nickname UNIQUE, token UNIQUE, created_at)
places (id, user_id → users, city_id, name, category_id, sub_categories,
        lat, lng, address, note, created_at)
votes  (place_id → places, user_id → users, value ±1,
        PRIMARY KEY (place_id, user_id))
```
