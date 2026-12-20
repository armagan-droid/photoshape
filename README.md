# photoshape — spec paketi

Kod adı: **photoshape** (ürün adı sonra belirlenecek). Spec dili Türkçe; kod ve teknik terimler İngilizce; kullanıcıya görünen metinler Türkçe + İngilizce.

## Spec Kit'te kullanım

1. `constitution.md` → `/speckit.constitution` (ya da doğrudan `.specify/memory/constitution.md`)
2. Her `specs/0X-*.md` dosyası sırayla → `/speckit.specify`
3. Her spec için `/speckit.clarify`. Dosyaların sonundaki "Açık sorular" ve `[NEEDS CLARIFICATION]` işaretleri bu adımda kapatılır.
4. `/speckit.plan`: `docs/ortak-kamera-paketi.md` plan aşamasına bağlam olarak verilir.
5. `/speckit.tasks` → `/speckit.implement`

## Yol haritası

> **Yön değişikliği (2026-11-21):** İlk sürüm hazır görünümler (filtre şeridi) etrafında kurulmuştu. Cihazda denendiğinde ortaya bir filtre uygulaması çıktı; ürün vaadi bu değil. Uygulama artık **örnek fotoğrafla başlar**: kullanıcı beğendiği fotoğrafı seçer, uygulama kamera ayarlarını o fotoğrafa göre yapar, açı/mesafe ve ışık için yönlendirir ve renk havasını otomatik eşleştirir. Hazır görünüm şeridi kullanıcıya gösterilmez; renk motoru (spec 03) arka planda kalır.
>
> **Öncelik (2026-11-21, ikinci karar):** Bir fotoğrafı "o fotoğraf gibi" yapan şeylerin sırası: kompozisyon, poz, ışık, en son renk. v1'in merkezi bu yüzden **örneğe göre yönlendirmedir** (spec 04): örnekte kişi varsa poz + kompozisyon + ışık, yoksa konu kompozisyonu + ışık. Örneğin yarı saydam taslağı canlı görüntünün üstünde durur (Constitution 1.2.0). Poz yönlendirmesi v4'ten v1'e taşındı; cilt tonu koruma ve ön kamera v4'te kalır.

> **Güncelleme (2026-12-04):** Seri çekim (06), Instagram paylaşımı (07a) ve ayırt edici akış (08) v1'de uygulandı. Ödeme ve kota (07b) kodda var, `PAYWALL_ENABLED = NO` ile v2'ye kadar kapalı. Geliştirilmiş özellikler daraltılmaz. En düşük cihaz iPhone 15 (Constitution 2.2.0).

| Sürüm | İçerik | Kategori |
|---|---|---|
| Ön hazırlık | 00 Test seti ve etiketleme | kafe/yemek |
| **v1 (MVP)**, tamamen ücretsiz | 01 Temel kamera · **05 Örnek fotoğraf (ana akış)** · **04 Örneğe göre kompozisyon, poz ve ışık yönlendirmesi** · 02 Akıllı pozlama ve beyaz dengesi (örneğe göre hedefler dahil) · 03 Tarif formatı ve renk motoru (arka planda) · 06 Seri çekim ve en iyi kare · 07a Instagram paylaşımı · 08 Paylaş menüsünden giriş, benzerlik halkası, örnek ve seninki · 09 İşaretlerle yönlendirme ve örneksiz kadraj · 10 Kişiyi yerleştirme ve doğru açı · 11 Ayrıntılı tarif (lens, mesafe, yükseklik, duruş, ışık türü, konunun adı) | kafe/yemek + kişiler |
| **v2** | 07b Ödeme ve kota (kodda hazır, kapalı) · görünüm paketleri | kafe/yemek |
| **v3** | Seyahat/manzara kategorisi | + seyahat |
| **v4** | Portre ayrıntıları: cilt tonu koruma, ön kamera, gruplarda göz kırpma | + portre |
| İleride | Fotoğrafçı imzalı örnek paketleri (gelir paylaşımı) | — |

Seyahat ve portre kategorileri için spec'ler, o sürümlere gelindiğinde 04'ün yapısı örnek alınarak yazılacak.

## Dosyalar

- `constitution.md`
- `specs/00-test-seti.md`
- `specs/01-temel-kamera.md`
- `specs/02-akilli-pozlama.md`
- `specs/03-hazir-gorunumler.md`
- `specs/04-kafe-kompozisyon.md`
- `specs/05-referanstan-tarif.md`
- `specs/06-seri-cekim.md`
- `specs/07-paylasim-ve-odeme.md`
- `specs/08-ayirt-edici-akis.md`
- `specs/09-ornegsiz-kadraj.md`
- `specs/10-kisiyi-yerlestirme.md`
- `specs/11-ayrintili-tarif.md`
- `docs/ortak-kamera-paketi.md`
