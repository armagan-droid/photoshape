# Spec 00 — Etiketli test seti ve etiketleme yapısı

> `/speckit.specify` girdisi. Sürüm: MVP öncesi altyapı. Bağımlılık: yok. Diğer bütün "beyin" spec'leri bu sete dayanır.
>
> **2026-12-04, tutarlılık geçişi (docs/spec-inceleme.md 6, 7, 9, c):** Kotalara kompozisyon çifti ayrımı eklendi (spec 04 SC-002). `split` alanı önerildi (açık soru 5). Sürümlere göre genişlemeler bölümü eklendi. Bu setteki kabul kriterlerinin "gösterge" olduğu yazıldı. Kod görevleri `00-test-seti.tasks.md` içinde.

## Ne ve neden

Uygulamanın "beyni" (pozlama kararı, renk işleme, sahne sınıflandırma, kompozisyon puanlama) Claude Code tarafından telefon olmadan test edilebilmeli (Constitution IV). Bunun için gerçek koşullarda çekilmiş, insan tarafından etiketlenmiş ve repoda yaşayan bir fotoğraf setine ihtiyaç var.

Seti geliştirici kendisi çekecek: ilk aşamada kafe/yemek kategorisinden 30–50 kare. Bu spec şunları tanımlar:
- setin içeriği,
- her kare için zorunlu etiketler,
- zor durumların asgari sayısı,
- setin doğrulanma şekli.

Amaç, her beyin özelliğinin "çalışıyor mu?" sorusuna sayıyla cevap verebilmek.

## Kullanıcı senaryoları

### Hikâye 1 — Geliştirici seti çekip etiketler (P1)

Geliştirici, telefonun kendi Kamera uygulamasıyla HEIC formatında, mümkünse Portre modunda (derinlik verisi için) kafe/yemek fotoğrafları çeker. Her kare için bir etiket dosyası doldurur.

**Kabul senaryoları**
1. **Verilen:** bir kare ve doldurulmuş etiket dosyası. **Olduğunda:** doğrulama aracı çalıştırılır. **O zaman:** eksik ya da geçersiz alan varsa kare adıyla birlikte raporlanır.
2. **Verilen:** etiket dosyası olmayan bir kare. **Olduğunda:** doğrulama çalışır. **O zaman:** kare "etiketsiz" olarak listelenir ve testlerde kullanılmaz.

### Hikâye 2 — Bir beyin testi seti alt kümeye göre kullanır (P1)

Bir test, örneğin "loş ortam ve sarı ışık" etiketli kareleri seçip yalnızca onlar üzerinde çalışabilir.

**Kabul senaryoları**
1. **Verilen:** etiketli bir set. **Olduğunda:** bir test belirli etiket değerleriyle filtreleme ister. **O zaman:** yalnızca o etiketlere sahip kareler döner ve sonuç deterministiktir.

### Hikâye 3 — Set büyüdükçe kapsam raporu üretilir (P2)

Doğrulama aracı, her etiket değerinden kaç kare olduğunu ve zor durum kotalarının dolup dolmadığını raporlar.

## Etiketleme yapısı

**Kişili kareler (2026-12-09):** Yüzü görünen kişili kareler geliştiricinin telefonunda ve Mac'te yerel kalır, depoya girmez (depo herkese açık). Etiket dosyaları da onlarla birlikte yerelde durur; ölçüm yerelde çalışır.

Her kare için aynı ada sahip bir etiket dosyası bulunur (örneğin `IMG_0012.heic` + `IMG_0012.json`). Etiketler İngilizce anahtar ve değerlerle yazılır. Serbest not alanı Türkçe olabilir.

| Alan | Zorunlu | Değerler | Açıklama |
|---|---|---|---|
| `id` | evet | dosya adı | Benzersiz |
| `category` | evet | `cafe_food` (ileride `travel`, `portrait`) | Kategori |
| `scene_type` | evet | `drink_closeup`, `food_top_down`, `food_angled`, `table_spread`, `cafe_interior`, `other` | Sahne türü. Spec 04'teki kompozisyon şablonlarıyla aynı liste |
| `light` | evet, birden fazla değer olabilir | `window_daylight`, `outdoor_daylight`, `warm_indoor` (sarı iç mekân), `cool_indoor` (floresan/beyaz LED), `mixed`, `backlit`, `dim` | Işık durumu |
| `exposure` | evet | `good`, `under`, `over` | İnsan yargısı: bu kare iyi pozlanmış mı? |
| `white_balance` | evet | `neutral`, `warm_cast`, `cool_cast`, `green_magenta_cast` | İnsan yargısı: renk kayması var mı? |
| `highlights_clipped` | evet | `true` / `false` | Beyaz tabak, pencere gibi patlamış alan var mı? |
| `sharpness` | evet | `sharp`, `motion_blur`, `focus_miss` | Netlik |
| `composition` | evet | `good`, `bad` | İnsan yargısı |
| `composition_issue` | `composition = bad` ise | `too_close`, `too_far`, `tilted`, `subject_cut`, `cluttered_edges`, `off_center_unintended`, `wrong_angle` | Ana sorun |
| `subject_region` | ana konu varsa evet (`cafe_interior` gibi ana konusu olmayan sahnelerde isteğe bağlı) | tek dikdörtgen: `x`, `y`, `w`, `h` | Ana konunun bölgesi (tabak, fincan). Birden fazla konu varsa en önemlisi işaretlenir |
| `neutral_region` | `light` içinde `warm_indoor` ya da `mixed` varsa evet; diğer karelerde isteğe bağlı | bir ya da daha fazla dikdörtgen: `x`, `y`, `w`, `h` | Gerçekte beyaz ya da gri olan yüzey (tabak, fincan, peçete). Patlamış alan işaretlenmez |
| `people_visible` | evet | `none`, `hands`, `faces` | İleride cilt tonu testleri için |
| `has_depth` | otomatik | `true` / `false` | Dosyadan okunur, elle girilmez |
| `device`, `lens` | otomatik | — | Dosyadan okunur |
| `camera_angle` | hayır (2026-11-23) | `top_down`, `angled`, `eye_level` | Çekim açısı. Spec 05 SC-007. Boşsa `scene_type`'tan türetilmez, kare açı ölçümüne girmez |
| `light_direction` | hayır (2026-11-23) | `left`, `right`, `front`, `back`, `top`, `diffuse` | Konuya ışık nereden geliyor, fotoğrafı çekenin gözünden. `diffuse`: belirgin bir yön yok. Spec 05 SC-008 |
| `light_quality` | hayır (2026-11-23) | `soft`, `hard` | Gölge kenarları yumuşak mı keskin mi. Spec 05 SC-009 |
| `burst_id` | hayır (2026-11-25) | metin | Aynı seri çekimin kareleri aynı değeri taşır. Spec 06 SC-001, SC-002 |
| `eyes_closed_count` | hayır (2026-11-25) | 0 ve üstü tam sayı | Gözü kapalı görünen kişi sayısı. Spec 06 SC-002 |
| `people_count` | hayır (2026-12-09) | 0–6 tam sayı ya da `many` | Karedeki ana kişi sayısı, arka plandakiler hariç. Spec 10 SC-004 |
| `people_feet` | hayır (2026-12-09) | nokta listesi: `x`, `y` | Her ana kişinin iki ayağının ortası; ayaklar görünmüyorsa boş. Spec 10 |
| `camera_height` | hayır (2026-12-09) | `above`, `right`, `below` | Telefon, kadraja göre doğru yüksekliğin (yakın: göz, belden yukarı: göğüs, tam boy: bel) üstünde mi, doğru mu, altında mı. Spec 10 SC-004 |
| `subject_name` | hayır (2026-12-20) | `cup`, `drink`, `food`, `dessert`, `bread`, `flower`, `plant`, `dog`, `cat`, `book`, `building`, `landscape`, `sea`, `car`, `other` | Konunun ne olduğu, spec 11'in listesinden. Spec 11 SC-003 |
| `posture` | hayır (2026-12-20) | `standing`, `sitting`, `other` | Ana kişi ayakta mı, oturuyor mu. Spec 11 SC-004 |
| `gaze` | hayır (2026-12-20) | `camera`, `left`, `right`, `down`, `away` | Ana kişinin baktığı yer, çekenin gözünden. Spec 11 SC-004 |
| `shot_height` | hayır (2026-12-20) | `knee`, `waist`, `eye`, `above` | Kameranın kişiye göre yüksekliği (örnek fotoğrafta). `camera_height`'tan ayrıdır. Spec 11 SC-004 |
| `light_type` | hayır (2026-12-20) | `golden`, `window`, `overcast`, `night`, `flash`, `other` | Işığın türü. Spec 11 SC-005 |
| `face_light` | hayır (2026-12-20) | `left`, `right`, `even` | Ana yüzün aydınlık tarafı, çekenin gözünden. Spec 11 SC-005 |
| `tilted` | hayır (2026-12-20) | `true`, `false` | Kadraj bilerek eğik mi. Spec 11 |
| `pair_id` | hayır | serbest | Aynı sahnenin farklı denemelerini bağlar (örneğin iyi ve kötü pozlanmış hali) |
| `split` | hayır (2026-12-04, açık soru 5 kararı) | `train`, `test` | Karenin bir modeli eğitmek için mi, ölçmek için mi kullanılacağı. Boşsa `test` sayılır. Eğitimde kullanılan kare hiçbir kabul kriterinin ölçümüne girmez (spec 04 FR-010) |
| `notes` | hayır | serbest | — |

### Bölge etiketleri

- Koordinatlar 0–1 arasına normalize edilir. Başlangıç sol üst köşedir. Koordinatlar görüntünün yönelimi uygulanmış, yani Fotoğraflar'da görüldüğü hali üzerinde verilir.
- Dikdörtgen görüntü sınırları içinde kalmalıdır ve genişliği ile yüksekliği sıfırdan büyük olmalıdır.
- Bu etiketleri kullanan kabul kriterleri:
  - spec 02 SC-003 (`neutral_region`: renk kayması ölçümü),
  - spec 02 SC-004 (`subject_region`: ters ışıkta konu parlaklığı).
  Sonradan şunlar da bu etiketlerden yararlanabilir: spec 04 (kompozisyon ve kesik konu), spec 06 (konu netliği).
- Bu alanlar yeni olduğu için eklenmeleri mevcut etiket dosyalarını bozmaz (FR-007). Koşullu zorunluluk yalnızca `--strict` doğrulamada ya da eksiklik olarak raporlanır; plan aşamasında hangisinin kullanılacağına karar verilir.

## Zor durum kotaları (asgari)

Set aşağıdaki kotaları sağlamadan beyin spec'lerinin kabul kriterleri "ölçüldü" sayılmaz:

| Durum | Asgari kare |
|---|---|
| `mixed` ışık (pencere + sarı lamba gibi) | 5 |
| `backlit` (ters ışık: pencere önünde fincan gibi) | 5 |
| `dim` (loş kafe, akşam) | 5 |
| `warm_indoor` (sarı iç mekân ışığı) | 5 |
| `exposure = under` | 4 |
| `exposure = over` | 4 |
| `highlights_clipped = true` | 3 |
| `composition = bad` | 8; her `composition_issue` değerinden en az 1 |
| `has_depth = true` | 10 |
| Her `scene_type` değeri (`other` hariç) | 3 |
| `pair_id` ile eşlenmiş iyi/kötü çift | 5 çift; bunların en az 3'ü kompozisyon çifti (açık soru 6 kararı) |

**Çift türleri (2026-12-04, plan "Kararlar" ile aynı tanım):** Aynı `pair_id`'yi taşıyan grupta en az bir kare `exposure = good` ve en az bir kare `exposure ≠ good` ise grup bir **pozlama çifti**dir. Aynı şey `composition` için geçerliyse grup bir **kompozisyon çifti**dir. Bir grup ikisi birden olabilir. Kapsam raporu iki türü ayrı sayar. Spec 04 SC-002 yalnızca kompozisyon çiftlerini, spec 02 ve spec 05 SC-015 yalnızca pozlama çiftlerini kullanır.

Kötü pozlanmış örnekleri elde etmek için aynı sahne, telefonun Kamera uygulamasında pozlama bilerek kaydırılarak tekrar çekilebilir. Böyle kareler `pair_id` ile bağlanır.

## Kotalar ve kabul kriterlerinin gücü (2026-12-04)

- 30–50 kare istatistiksel güven vermez. Örneğin 5 karelik bir kotada bir karenin yanlış çıkması sonucu %20 değiştirir. Bu yüzden bu sette ölçülen her kabul kriteri bir **gösterge**dir: bir yanlışı yakalar, ama "çalışıyor" demek için yeterli değildir.
- **Kotaları karşılamak "çalışıyor" demek değildir.** Kota yalnızca ölçümün yapılabileceği en küçük örneklemi tanımlar.
- Her ölçüm sonucu kaç kare üzerinde ölçüldüğüyle birlikte yazılır (örneğin "%80, 5 karenin 4'ü").
- Set büyüdükçe eşikler yeniden değerlendirilir. Constitution'daki kural geçerlidir: eşikler yalnızca yükseltilebilir, düşürmek için gerekçe yazılır (Geliştirme Akışı 5).

## Sürümlere göre genişlemeler

Yeni alanlar isteğe bağlıdır ve mevcut etiket dosyalarını bozmaz (FR-007).

| Genişleme | Sürüm | Alanlar | Kullanan kriterler | Durum |
|---|---|---|---|---|
| Bölge etiketleri | v1 | `subject_region`, `neutral_region` | spec 02 SC-003, SC-004 | Şemada (2026-11-20) |
| Okuma etiketleri | v1 | `camera_angle`, `light_direction`, `light_quality` | spec 05 SC-007..SC-009 | Şemada (2026-11-23) |
| Seri çekim | spec 06 | `burst_id`, `eyes_closed_count`; seri içindeki her karede ayrıca `sharpness` | spec 06 SC-001, SC-002 | Şemada (2026-11-25) |
| Ekran görüntüsü seti | spec 05 | `TestSet/screenshots/` alt dizini; her görüntüde `app` (`instagram`, `pinterest`, `other`), `theme` (`light`, `dark`), `carousel` (`true`/`false`), `photo_region` (tek dikdörtgen, bölge etiketleriyle aynı kurallar) | spec 05 SC-003 | Şemada (2026-12-04) |
| Eğitim ayrımı | spec 04 | `split` | spec 04 FR-010 | Şemada (2026-12-04) |

**Sürüm notu:** README seri çekimi (spec 06) v3'e, paylaşım ve ödemeyi (spec 07) v2'ye koyuyor. Ama ikisi de kodda şimdiden var (spec 07'de ödeme kapalı). Etiketler bu yüzden şimdiden şemada. Çelişki docs/spec-inceleme.md'de raporlandı.

## Fonksiyonel gereksinimler

- **FR-001:** Set repoda ayrı ve belirli bir dizinde yaşar ve sürüm kontrolündedir.
- **FR-002:** Her etiket dosyası makine tarafından doğrulanabilir bir şemaya uyar. Şema, yukarıdaki tablonun tek doğru kaynağıdır.
- **FR-003:** Bir doğrulama aracı şunları raporlar: eksik/geçersiz etiketler, etiketsiz kareler, kota doluluk durumu ve her etiket değerinin dağılımı.
- **FR-004:** Beyin testleri sete yalnızca etiketlere göre filtreleme yapan tek bir erişim noktasından ulaşır. Dosya yolları testlere gömülmez.
- **FR-005:** Otomatik alanlar (`has_depth`, `device`, `lens`) dosyanın kendisinden çıkarılır, elle girilmez.
- **FR-006:** Test seti uygulama derlemesine girmez.
- **FR-008:** Doğrulama aracı bölge etiketlerinin geçerliliğini denetler: sınırlar içinde olma, sıfırdan büyük alan, koşullu zorunluluk.
- **FR-009:** Bölge etiketlerini girmek piksel koordinatı elle hesaplamayı gerektirmez. Etiketleyici bölgeyi kare üzerinde görerek işaretleyebilmelidir. Yöntem plan aşamasında seçilir.
- **FR-007:** Set ileride yeni kategoriler (seyahat, portre) ve referans ekran görüntüleri (spec 05) için genişletilebilir. Yeni kategori eklemek mevcut etiket dosyalarını bozmaz.

## Temel varlıklar

- **TestFrame:** görüntü, varsa derinlik haritası, çekim meta verisi.
- **FrameLabels:** yukarıdaki etiketler.
- **CoverageReport:** kota ve dağılım raporu.

## Başarı kriterleri

- **SC-001:** Doğrulama aracı tüm set üzerinde iPhone'a ihtiyaç duymadan, macOS'ta 10 saniyenin altında çalışır.
- **SC-002:** MVP beyin spec'leri (02, 03, 04, 05) ölçülmeden önce set en az 30 kareye ulaşmış ve tüm kotaları sağlamıştır. Bu bir ön koşuldur, yeterlilik değildir ("Kotalar ve kabul kriterlerinin gücü").
- **SC-004 (2026-12-04):** Kapsam raporu pozlama çiftlerini ve kompozisyon çiftlerini ayrı sayar; bir grup her iki türün koşulunu sağlıyorsa iki türde de sayılır. Ölçüm: TestSetKit birim testi.
- **SC-003:** Aynı set ve aynı kodla iki ardışık test çalıştırması aynı sonucu verir.

## Elle yapılacaklar

- Çekim ve etiketleme geliştirici tarafından yapılır. Bölge etiketleri dahil kare başına 2–3 dakika hedeflenir.

## Açık sorular

1. **Repo boyutu:** 50 HEIC kare + derinlik verisi yaklaşık 150–250 MB eder. Büyük dosya depolama (örneğin Git LFS) kullanılacak mı, yoksa set repo dışında mı tutulacak? Plan aşamasında karar verilecek; spec'in gereği yalnızca sürümlü olması.
2. **Arka plandaki insanlar:** Kafede başka insanların yüzü kareye girebilir. Repo gizli olsa bile bu kareler sette kalmalı mı, yoksa çekimde kaçınılmalı mı?
3. **Etiket tutarlılığı:** `exposure = good` gibi yargılar kişiseldir. Tek etiketleyici (sen) yeterli mi? Yoksa zor durumlarda ikinci bir kişinin görüşü alınmalı mı?
4. Uygulama hazır olduğunda setin bir kısmı photoshape'in kendi kamerasıyla yeniden çekilmeli mi? Ham çekim meta verisi (uygulamanın verdiği pozlama kararı dahil) ancak o zaman elde edilir.
5. **`split` alanı — kapandı (2026-12-04): (a) aynı sette `split` alanı.** Gerekçe: etiketleme aracı ve şema aynı kalır. Soru: Spec 04'ün sınıflandırıcısı Create ML ile eğitilirse eğitim verisi test verisinden ayrı olmalı (spec 04 FR-010). İki yol var: (a) aynı sette `split` alanı, (b) ayrı bir eğitim seti dizini. Öneri (a), çünkü etiketleme aracı ve şema aynı kalır. Spec 04 planından önce karar verilmeli. Sınıflandırıcı eğitilmezse (Vision'ın hazır sınıflandırması yeterse) alan gerekmez.
6. **Kompozisyon çifti sayısı — kapandı (2026-12-04): 5 çiftin en az 3'ü.** Spec 04 SC-002 en az 3 çiftle ölçülür; pozlama kriterleri için en az 2 pozlama çifti kalır. Bir grup iki türü birden sağlayabildiği için 5 grupla ikisi de karşılanabilir.
7. **Ekran görüntüsü seti — kapandı (2026-12-04):** tablodaki alanlar (`app`, `theme`, `carousel`, `photo_region`), `TestSet/screenshots/` alt dizininde, aynı doğrulama aracıyla. Telif: spec 05 açık soru 1 (kendi hesabın ya da izinli hesaplar).
