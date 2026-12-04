# Spec paketi incelemesi — 2026-11-20 (durum: 2026-12-04)

`/speckit.clarify` öncesi tutarlılık kontrolü. Her madde, kapatıldığında ilgili spec'e ya da constitution'a işlenmelidir.

## Ortam (güncel: 2026-12-04)

- **Spec Kit CLI kurulu değil**, `.specify/` dizini yok. Plan ve görev dosyaları elle yazılıyor (`specs/*.plan.md`, `*.tasks.md`).
- **Xcode 27.2 kurulu ve çalışıyor.** iOS simülatörleri kurulu; UI testleri iPhone 17 simülatöründe `scripts/test-app.sh` ile çalışıyor. Spec 01 Xcode'a takılı değil: uygulandı ve gerçek cihazda (iPhone 17) çalıştırıldı. (2026-11-20 notundaki "simülatör bileşenleri yok" durumu kapandı.)
- **Test cihazı iPhone 17.** En düşük desteklenen cihaz iPhone 15 (Constitution 2.2.0); iPhone 15 yokken ölçümler iPhone 17'de yapılıp cihaz adıyla yazılır, yayından önce iPhone 15'te doğrulanır.
- **git-lfs kurulu** ve bu depo için etkin. Repo herkese açık (PUBLIC). `TestSet/` altına kare commit etmeden önce görünürlük kararı verilmeli. Test seti hâlâ boş.

## Kapatılanlar (2026-11-20)

- **1:** (a) seçildi, kural Constitution III'e (v1.1.0) iki kol olarak yazıldı. Şablonlu tarif + uyuşmazlık → ipuçları kapanır. Şablonsuz tarif → sahnenin varsayılanı. Spec 04 Hikâye 4, FR-005 ve açık soru 1; spec 05 Hikâye 3/2 güncellendi.
- **2:** Liste ekrana göre değil etkiye göre sınırlandı (Constitution II, v1.1.0): "çekim kontrolleri (kapalı liste)" ve "eylem ve gezinme öğeleri (açık grup)".
- **3:** Spec 03 "v4" olarak düzeltildi.
- **4:** `subject_region` ve `neutral_region` spec 00'a eklendi (FR-008, FR-009). Spec 02 SC-003/004 bu alanlara bağlandı. TestSetKit şeması, testleri, `testset-labeler` ve `TestSet/README.md` güncellendi (2026-11-20, plan: "Kararlar (bölge etiketleri)").

## Constitution ile çelişkiler (karar gerekir)

1. **Spec 04 açık soru 1, öneri (b) ↔ Constitution III.** Constitution "sahne türü uyuşmuyorsa kompozisyon ipuçları kapanır" diyor. Önerilen (b) ise sahnenin varsayılan şablonuna geçilmesi. (b) seçilirse Constitution III'te bir istisna yazılmalı: "tarifin şablonu yoksa sahnenin varsayılanı kullanılır; şablon varsa ve uyuşmuyorsa ipuçları kapanır". Bu, FR-005 ile de tutarlı olur.
2. **Constitution II kontrol listesi kapalı bir liste, ama spec'ler başka dokunulabilir öğeler ekliyor:** son çekim önizlemesi ve "Paylaş" (01), "kendi fotoğrafını ekle", yeniden adlandır ve sil (05), "diğer kareler" (06), "Instagram'a gönder", ödeme ekranı ve geri yükleme (07). Öneri: listenin "çekim ekranındaki kamera kontrolleri" için geçerli olduğu açıkça yazılsın (PATCH ya da MINOR).
3. **Cilt tonu koruma sürümü.** Spec 03 "portre kategorisine (v3+) taşındı" diyor; README ve spec 06 portreyi v4'e koyuyor. Spec 03 "v4" olarak düzeltilmeli.

## Spec'ler arası boşluklar

4. **Spec 02'nin SC-003 ve SC-004 kriterleri, spec 00'da bulunmayan bölge etiketlerine ihtiyaç duyuyor.** SC-003 "nötr referans bölgesi" (beyaz tabak, fincan), SC-004 ise "konu bölgesi" ister. Spec 00'a isteğe bağlı `subject_region` ve `neutral_region` alanları (normalize dikdörtgen) eklenmeli. Eklemek mevcut etiket dosyalarını bozmaz (FR-007). Kareler etiketlenmeden önce karar verilirse kareler ikinci kez açılmaz.
5. **Spec 02 SC-001/SC-002 hareketsiz kare üzerinde ölçülüyor**, ama karar "kameraya uygulanacak hedef değerler" üretiyor. Kararın bir kare üzerinde ölçülebilir bir düzeltme yönü/miktarı da vermesi gerekir. Bu bir plan konusu; spec 02 planında tanımlanmalı.
6. **Spec 04 SC-002 ve spec 00 çift tanımı.** "İyi/kötü çift" hem pozlama hem kompozisyon için kullanılıyor. Spec 00 planında şöyle yorumlandı: aynı `pair_id` içinde `exposure` ya da `composition` iyi/kötü ayrımı varsa grup bir çift sayılır. Spec 04 SC-002 yalnızca kompozisyon çiftlerini saymalı. 5 çiftin bir kısmı kompozisyon çifti olmalı.
7. **Spec 04 açık soru 4 (sınıflandırıcı eğitim verisi).** Create ML kullanılırsa eğitim seti test setinden ayrı olmalı. Bu, spec 00'da ikinci bir set ya da `split` alanı gerektirir. Spec 04 planından önce karar verilmeli.
8. **Spec 05 ↔ 07 karşılıklı bağımlılık** (kota ↔ ödeme ekranı). İkisi aynı sürümde olduğu için sorun yok, ama plan aşamasında önce erişim hakkı (07b) gelmeli.
9. **Spec 06'nın etiket alanları** (`burst_id`, `eyes_closed_count`) ve **spec 05'in ekran görüntüsü seti** (fotoğraf bölgesi doğruluğu) spec 00'ın genişlemeleri olarak yazılmalı. Bunlar v2/v3 işi.

## Küçük düzeltmeler

10. Spec 00'da `id` alanı dosya adıyla aynı olduğu için gereksiz. Tutuldu ve doğrulama aracı tutarlılığını denetliyor.
11. Spec 01 FR-001 ve spec 03 FR-006 birlikte okununca uygulama kamerayla açılıyor ve görünüm şeridi aynı ekranda. Tutarlı.
12. Konum (Constitution açık soru 1) ile görünüm gücünün hatırlanması (Constitution açık soru 2 = spec 03 açık soru 3) iki yerde soruluyor. Tek yerde kapatılmalı.

## Durum (2026-12-04, tutarlılık geçişi)

| Madde | Durum | Nerede işlendi |
|---|---|---|
| 1 Constitution III ↔ spec 04 uyuşmazlık | **Kapandı** (2026-11-20) | Constitution III (1.1.0) iki kol; spec 04 FR-005, Hikâye 4, açık soru 1. 2026-12-04'te hizası yeniden doğrulandı, değişiklik gerekmedi |
| 2 Constitution II kontrol listesinin kapsamı | **Kapandı** (2026-11-20) | Constitution II (1.1.0): etkiye göre ayrım. Bkz. çelişki K1 |
| 3 Spec 03 "v3+" → "v4" | **Kapandı** (2026-11-20) | `specs/03-hazir-gorunumler.md` satır 24 |
| 4 Bölge etiketleri | **Kapandı** (2026-11-20) | Spec 00 tablo + "Bölge etiketleri"; spec 02 SC-003/004; TestSetKit (00 tasks T9–T14). Bkz. K8 |
| 5 Spec 02 SC-001/002 ölçülebilirlik | **Kapandı** | Spec 02 FR-013, SC-001/002; `specs/02-akilli-pozlama.plan.md`; 02 tasks. Bandın başlangıç değeri (0,3 EV) planda, test setiyle ayarlanacak |
| 6 Spec 04 SC-002 yalnız kompozisyon çiftleri | **Kapandı** (en az 3 kompozisyon çifti) | Spec 04 SC-002; spec 00 "Çift türleri", SC-004; 00 tasks T16–T17. Kaç kompozisyon çifti: spec 00 açık soru 6 |
| 7 Eğitim / test ayrımı | **Kapandı** (`split` alanı; sınıflandırıcı şimdilik eğitilmiyor) | Spec 04 FR-010, açık soru 4; spec 00 `split` önerisi ve açık soru 5; 00 tasks T18 (karara bağlı) |
| 8 Spec 05 ↔ 07 bağımlılık | **Kapandı** | Spec 05 "Bağımlılık ve plan sırası"; spec 07 başlık notu. Bu sırayla uygulanmıştı |
| 9 Spec 05/06 etiket genişlemeleri | **Kapandı** (ekran görüntüsü seti `TestSet/screenshots/`) | Spec 00 "Sürümlere göre genişlemeler"; spec 06 açık soru 4 kapandı; ekran görüntüsü seti spec 00 açık soru 7, 00 tasks T19 |
| 10 Spec 00 `id` alanı | **Kapandı** (2026-11-20, tutuldu) | — |
| 11 Spec 01 FR-001 ↔ spec 03 FR-006 | **Kapandı** (tutarlı; şerit 2026-11-21'den beri yok) | — |
| 12 Konum ve görünüm gücü tek yerde | **Kapandı** | Constitution 2.1.1 "Açık sorular → Kapatılanlar"; spec 03 karar 3 atfı düzeltildi; spec 01 FR-006 zaten Constitution I'e atıf yapıyor |
| a Spec 02 MVP kapsamını daraltma | **Kapandı: daraltılmaz** (geliştirici) | Spec 02 açık soru 5 |
| b Spec 04 ilk dilim | **Kapandı** | Spec 04 "İlk dilim" (spec 01 bağımlılıkları dahil) |
| c Test seti boyutu | **Kapandı** | Spec 00 "Kotalar ve kabul kriterlerinin gücü", SC-002; spec 02 SC-001/002 ortak not |
| d Spec 05 başarısızlık davranışı | **Kapandı** (bugünkü davranış; hazır görünüme düşülmez; spec 05 v1 ana akış) | Spec 05 "Başarısızlık davranışı"; "hazır görünüme düşme" ve "MVP vaadini taşımaz" spec 05 açık soru 15. Bkz. K2 |
| e Ortam | **Kapandı** | Bu belgenin "Ortam" bölümü. Bkz. K6 |

## Çelişkiler (2026-12-04 geçişinde bulundu; sessizce seçilmedi)

- **K1 — Constitution II'nin kapsamı.** 2026-12-04 görev listesi listenin "yalnızca çekim ekranındaki kamera kontrolleri" için geçerli olmasını istiyor. 1.1.0'da bilerek başka bir ayrım seçildi: ekrana göre değil etkiye göre ("hangi ekranda olursa olsun"). Ekrana göre bir sınır, başka bir ekrandaki kalıcı bir çekim ayarını (ör. "yönlendirmeleri kapat") listenin dışına çıkarırdı. İstenen sonuç (son çekim önizlemesi, Paylaş, yeniden adlandır/sil, diğer kareler, Instagram'a gönder, ödeme ve geri yükleme listenin dışında) bugünkü metinle zaten sağlanıyor. Metin değiştirilmedi.
- **K2 — Spec 05'in yeri.** Madde d spec 05'i "v2, MVP vaadini taşımayan, en riskli kısım" olarak tarif ediyor ve başarısızlıkta "yakın hazır görünüme düşülsün" diyor. README'nin 2026-11-21 yön değişikliğinden beri spec 05 v1'in ana akışı ve hazır görünüm şeridi kullanıcıya gösterilmiyor (spec 03, spec 05 FR-007). Bugünkü davranış spec 05 "Başarısızlık davranışı"na yazıldı, karar açık soru 15'te.
- **K3 — Spec 02'nin kapsamı.** Madde a MVP'de daraltmayı öneriyor. 2026-11-22 cihaz denemesinden sonra spec 02 bilerek güçlendirildi ve kodda örneksiz çekimde de çalışıyor. Açık soru olarak yazıldı.
- **K4 — README yol haritası ile kod.** README spec 06'yı v3'e, spec 07'yi v2'ye koyuyor; ikisi de bu dalda uygulanmış (spec 07'de ödeme `PAYWALL_ENABLED = NO` ile kapalı). Spec 08 README'de yok. Spec 06 başlığı da hâlâ "v3" diyor. README bu geçişin dosya kapsamı dışında olduğu için değiştirilmedi.
- **K5 — Ölçüm cihazı.** Constitution (Ek Kısıtlar, Geliştirme Akışı 4) ve birçok spec "iPhone 12'de ölçülür" diyor. Elde iPhone 12 yok; test cihazı iPhone 17 (spec 05 Hikâye 9 zaten iPhone 17 diyor). En düşük desteklenen cihazda ölçüm şartı karşılanamıyor. Constitution değişikliği gerekebilir; karar geliştiricinin.
- **K6 — "Xcode kurulu değil" varsayımı.** Görev listesindeki madde e, spec 01'in Xcode'a takılı olduğunu söylüyor. Xcode 27.2 kurulu, spec 01 uygulandı ve cihazda çalışıyor. "Ortam" bölümü buna göre yazıldı.
- **K7 — Madde 1'in adı.** Görev listesi kararı "öneri (b)" olarak anıyor; bu belge ve spec 04 aynı kuralı "(a) + ikinci kol" olarak anıyor. İçerik aynı (şablon yoksa sahnenin varsayılanı, şablon varsa ve uyuşmuyorsa ipuçları kapanır). Değişiklik gerekmedi.
- **K8 — TestSetKit.** Görev listesi bölge etiketleri için TestSetKit'e dokunulmamasını ve kod görevlerinin eklenmesini istiyor; bölge etiketlerinin kodu 2026-11-20'de yazılmıştı (00 tasks T9–T14, işaretli). Yeni kod görevleri yalnızca bu geçişin yeni maddeleri için eklendi (T16–T20).
- **K9 — Spec 05 başlığı ve "Ne ve neden".** Başlık hâlâ "Referans ekran görüntüsünden görünüm tarifi çıkarma"; "Ne ve neden" özelliğin "ödeme ekranıyla aynı sürümde" geldiğini söylüyor. Başlık notu ise spec'in v1 ana akışı olduğunu söylüyor. Metin, K2'nin kararı verilince birlikte güncellenmeli.

## Kararlar (2026-12-04, PR #1 üzerine)

Geliştirici: "Geliştirilen özellikleri daraltma. iPhone 12 değil 15'ten başlasın. Diğerlerine sen karar ver."

- **K1:** Bugünkü etkiye göre ayrım kalır. Kapandı.
- **K2, K9:** Spec 05 v1'in ana akışı olarak kalır, daraltılmaz. Okunamayan görüntüde bugünkü kısa cümle kalır (spec 05 açık soru 15). Spec 05'in başlığı ve "Ne ve neden" metni güncellendi. Kapandı.
- **K3:** Spec 02 daraltılmaz (geliştirici). Kapandı.
- **K4:** README yol haritası güncellendi: 06, 07a ve 08 v1'de; 07b v2'de (kodda, kapalı). Spec 06 ve 07 başlıkları da güncellendi. Kapandı.
- **K5:** En düşük cihaz iPhone 15 (Constitution 2.2.0, geliştirici). Spec'lerdeki "iPhone 12" ifadeleri iPhone 15 oldu. Kapandı.
- **K6, K7, K8:** Bilgi; işlem gerekmedi. Kapandı.
- Spec 00 açık sorular 5 (`split`), 6 (en az 3 kompozisyon çifti), 7 (ekran görüntüsü seti); spec 04 açık soru 4 (sınıflandırıcı şimdilik yok); spec 05 açık soru 1 (telif) kapandı.
- Constitution 2.1.1 ve 2.2.0 geliştiricinin onayıyla işlendi.
