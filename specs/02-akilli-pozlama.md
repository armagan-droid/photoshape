# Spec 02 — Akıllı otomatik pozlama ve beyaz dengesi

> `/speckit.specify` girdisi. Sürüm: **MVP (v1)**. Bağımlılık: 00 (test seti), 01 (temel kamera), 05 (örnekten çekim hedefleri).
>
> **2026-11-21:** Örnek fotoğraf seçildiğinde karar, örneğin hedef parlaklığına ve sıcaklık eğilimine göre önyargı alır (FR-004, spec 05 FR-009). Açık soru 3 bu yönde kapandı: alan MVP'de kullanılır.
>
> **2026-12-04, tutarlılık geçişi (docs/spec-inceleme.md 5, a):** SC-001/SC-002 tek kare üzerinde ölçülebilir hale getirildi (FR-013); ölçüm ayrıntısı `02-akilli-pozlama.plan.md`'de. MVP kapsamının daraltılması önerisi açık soru 5 olarak eklendi.
>
> **2026-11-22 (cihaz denemesi):** Kullanıcı ışık ve pozlamanın ayarlandığını hissetmedi; ölçülen ayar çeyrek kademe kadardı. Bu yüzden: konuya göre ölçme ve parlak alan koruması önce gelir (FR-009), uygulama yaptığı ayarı sade bir cümleyle söyler (FR-010), önizlemeye basılı tutunca ayarsız görüntü gösterilir (FR-011, Constitution 1.3.0).

### Hikâye 7 — Ne yaptığını görür (P1, 2026-11-22)

**Kabul senaryoları**
1. **Verilen:** uygulama belirgin bir ayar yaptı (ör. ters ışıkta kişiyi aydınlattı). **O zaman:** kısa süre "Işık kişiye göre ayarlandı" gibi bir cümle görünür. Aynı cümle sık tekrarlanmaz.
2. **Verilen:** kullanıcı önizlemeye basılı tutuyor. **O zaman:** uygulamanın ayarları olmadan görüntü görünür ("Ayarlar olmadan" yazısıyla). Bırakınca ayarlı görüntüye döner.

## Ne ve neden

"Instagram görünümü"nün çoğu çekimden sonraki renk işlemeden gelir (spec 03). Ama renk işleme ancak iyi bir ham kare üzerinde iyi çalışır. Patlamış bir beyaz tabak geri getirilemez. Sarı lambayla turuncuya dönmüş bir latte de her filtrede kötü görünür.

Bu spec, çekimin kendisinin işlemeye en uygun "temeli" atmasını sağlar:
- parlak alanlar korunur,
- gölgeler okunur kalır,
- renkler doğal ve tarafsız olur,
- kare titreme bulanıklığı olmadan net çekilir.

Bunu kullanıcı hiçbir ayara dokunmadan alır. Kafede ve yemek masasında iPhone'un varsayılan otomatiğinin zorlandığı durumlar öncelikli hedeftir: pencere önünde ters ışık, loş ortam, sarı iç mekân ışığı ve karışık ışık.

**Sınır:** Bu spec "doğru ve işlenebilir" kareyi hedefler, "güzel" kareyi değil. Sıcaklık, kontrast ya da soluk ton gibi estetik kararlar görünüm tarifine (spec 03) aittir. Beyaz dengesi kararı tarafsıza yakın bir temel arar. Tarif sıcak bir hava istiyorsa bu sıcaklığı çekimden sonra ekler.

## Kullanıcı senaryoları

### Hikâye 1 — Pencere önündeki fincan (ters ışık) (P1)

Kullanıcı arkası pencereye dönük bir kahveyi çeker.

**Kabul senaryoları**
1. **Verilen:** konu ters ışıkta. **Olduğunda:** çekim yapılır. **O zaman:** konu karanlık bir siluete dönüşmez. Pencere tamamen beyaza patlayabilir, ama konunun üzerindeki ayrıntı (köpük deseni, fincan kenarı) okunur.

### Hikâye 2 — Loş kafe (P1)

**Kabul senaryoları**
1. **Verilen:** loş ortam ve elde tutulan telefon. **Olduğunda:** çekim yapılır. **O zaman:** kare titreme bulanıklığı içermez. Gerekirse biraz gren kabul edilir, ama bulanıklık kabul edilmez.
2. **Verilen:** loş ortam. **Olduğunda:** çekim yapılır. **O zaman:** kare gerçek ortamdan belirgin şekilde aydınlık ya da "gece modu" gibi yapay görünmez.

### Hikâye 3 — Sarı iç mekân ışığı ve karışık ışık (P1)

**Kabul senaryoları**
1. **Verilen:** sarı lamba altında beyaz tabak. **Olduğunda:** çekim yapılır. **O zaman:** tabak turuncu değil, hafif sıcak bir beyaz görünür. Ortamın sıcak havası tamamen silinmez.
2. **Verilen:** bir yandan pencere, bir yandan sarı lamba. **Olduğunda:** çekim yapılır. **O zaman:** beyaz dengesi konuya (yemek ya da içecek) göre kurulur. Arka plandaki renk farkı kabul edilir.

### Hikâye 4 — Beyaz tabak ve parlak yüzeyler (P1)

**Kabul senaryoları**
1. **Verilen:** çerçevenin büyük kısmını kaplayan beyaz tabak ya da masa örtüsü. **Olduğunda:** çekim yapılır. **O zaman:** beyazlar patlamaz (tabak dokusu görünür) ve kare griye de kaçmaz.

### Hikâye 5 — Kullanıcının dokunuşu kararı yönlendirir (P2)

**Kabul senaryoları**
1. **Verilen:** kullanıcı bir noktaya dokunmuş (spec 01). **Olduğunda:** pozlama kararı verilir. **O zaman:** dokunulan bölge "konu" kabul edilir ve öncelik ona verilir.

### Hikâye 6 — Işık tavsiyesi için sinyal (P2)

**Kabul senaryoları**
1. **Verilen:** sahne çok loş ya da konu ters ışıkta ve pozlama kararı bunu tam düzeltemiyor. **Olduğunda:** karar verilir. **O zaman:** beyin "ışık zayıf" ya da "konu ters ışıkta" gibi bir sinyal üretir. Bu sinyali kullanıcıya tavsiye olarak gösterme işi spec 04'e aittir ("pencereye yaklaş", "ışığı yanına al").

## Uç durumlar

- Konu tespit edilemiyorsa (örneğin boş duvar) karar tüm sahneye göre verilir.
- Hızlı ışık değişiminde (birisi lambayı açarsa) canlı görüntü yumuşak geçer ve titremez.
- Titreyen yapay ışık (bazı LED'ler) çizgilenmeye yol açabiliyorsa, çekim bunu önleyen bir karar tercih eder.
- Kararın hesaplanamadığı her durumda iOS'un kendi otomatiği kullanılır. Kullanıcı hiçbir zaman hata görmez.
- Lens değişiminde karar yeni lens için yeniden kurulur.

## Fonksiyonel gereksinimler

- **FR-001:** Pozlama ve beyaz dengesi kararı, kamera bağlantısından ayrı bir beyin modülünde verilir. Girdileri: kare görüntüsü, kamera meta verisi (o anki ışık ölçümü, cihaz yeteneklerinin sınırları), isteğe bağlı konu bölgesi ve cihaz hareket bilgisi. Çıktısı, kameraya uygulanacak hedef değerlerdir. Bu modül macOS'ta test setiyle test edilebilir (Constitution IV).
- **FR-002:** Kararın öncelik sırası:
  1. titreme bulanıklığından kaçınmak,
  2. konudaki parlak alanları korumak,
  3. konuyu okunur parlaklıkta tutmak,
  4. renkleri tarafsıza yakın tutmak.
- **FR-003:** Beyaz dengesi sıcak ışıkta tamamen nötrlemez; ortamın sıcaklığından bir miktar bırakır. Bırakılacak miktar planda ayarlanabilir bir değerdir.
- **FR-004:** Karar, sahne türüne (spec 04'teki sınıflandırma) ve aktif görünüm tarifine göre önyargı alabilir. Örneğin "aydınlık, havadar" bir tarif hafif daha aydınlık bir temel isteyebilir. Bu önyargı, tarifteki isteğe bağlı bir alanla ifade edilir.
- **FR-005:** Canlı görüntüdeki değerler ile çekilen karenin değerleri aynı karardan türetilir. Kullanıcının ekranda gördüğü, çektiğiyle tutarlıdır.
- **FR-006:** Kararı uygulayan kamera katmanı, cihazın desteklemediği değerleri sessizce en yakın desteklenen değere sıkıştırır.
- **FR-007:** Beyin, spec 04'ün kullanacağı ışık durumu sinyalini üretir: `ok`, `dim`, `backlit`, `mixed`.
- **FR-008:** Bu özelliğin hiçbir kontrolü kullanıcıya gösterilmez (Constitution II).
- **FR-009 (2026-11-22):** Ölçüm konuya göre yapılır: kişi ya da belirgin nesne varsa pozlama noktası onun üstüne alınır ve parlaklık hedefi konunun parlaklığına göre kurulur. Parlak alan koruması önce gelir: konudaki en parlak bölge beyaza dayanacaksa parlaklık artırılmaz. Örnek varsa örneğin parlaklığı hedefe önyargı olarak eklenir. Kullanıcı dokunarak netleme yaptıysa birkaç saniye onun seçimi geçerlidir.
- **FR-010 (2026-11-22):** Uygulama belirgin bir ayar yaptığında sade bir cümleyle söyler (Constitution II, 1.3.0): ışığın konuya göre ayarlandığı, parlak yerlerin korunduğu, renklerin örneğe benzetildiği. Cümle kısa süre görünür, aynı cümle en fazla 10 saniyede bir gelir, yönlendirme cümlesiyle aynı anda görünmez.
- **FR-011 (2026-11-22):** Önizlemeye basılı tutunca renk eşleştirmesi ve parlaklık ayarı kaldırılmış görüntü gösterilir; bırakınca geri gelir. Çekilen fotoğrafı etkilemez.
- **FR-012 (2026-11-22):** Elde titreme bulanıklığını önlemek için enstantane üst sınırı konur; yetmezse ışık hassasiyeti yükselir (FR-002 öncelik 1).
- **FR-013 (2026-12-04):** Karar, kameraya uygulanacak hedef değerlerin yanında tek bir hareketsiz kare için ölçülebilir bir **düzeltme** de verir: yönü (aydınlat / karart / değişiklik gerekmez) ve miktarı (kademe, EV). Böylece SC-001 ve SC-002 canlı kamera olmadan, test setindeki kareler üzerinde ölçülür. Kare üzerindeki düzeltme ile canlı görüntüde uygulanan değer aynı karar fonksiyonundan gelir (FR-005).

## Temel varlıklar

- **ExposureInput:** kare, ölçüm meta verisi, cihaz sınırları, konu bölgesi, hareket bilgisi.
- **ExposureDecision:** hedef parlaklık, enstantane üst sınırı, ISO aralığı, beyaz dengesi hedefi, güven değeri.
- **LightingSignal:** `ok | dim | backlit | mixed`.

## Başarı kriterleri

Beyin kriterleri macOS'ta test setinde ölçülür:
- **SC-001:** `exposure = under` etiketli karelerin ≥ %90'ında FR-013 düzeltmesi "aydınlat", `exposure = over` karelerin ≥ %90'ında "karart" yönündedir. Ölçüm: her kare için kararın kare üzerindeki düzeltmesi (EV) okunur, işaretine bakılır; "değişiklik gerekmez" bandı içindeki düzeltme bu iki etikette hatalı sayılır.
- **SC-002:** `exposure = good` etiketli karelerin ≥ %85'inde FR-013 düzeltmesi "değişiklik gerekmez" bandında kalır. Bandın başlangıç değeri ve nasıl ölçüldüğü `02-akilli-pozlama.plan.md`'de; band test setiyle ayarlanır, ayarlandıktan sonra yalnızca daraltılabilir (Constitution, Geliştirme Akışı 5).
- **SC-001/SC-002 ortak:** Sonuç kaç kare üzerinde ölçüldüğüyle birlikte yazılır; bu setteki sonuç göstergedir (spec 00 "Kotalar ve kabul kriterlerinin gücü").
- **SC-003:** `warm_indoor` ve `mixed` etiketli karelerde, kararla düzeltilmiş görüntünün `neutral_region` etiketiyle (spec 00) işaretli bölgesindeki renk kayması, düzeltilmemiş haline göre en az %50 azalır. Tamamen sıfırlanmaz (FR-003).
- **SC-004:** `backlit` etiketli karelerde `subject_region` etiketiyle (spec 00) işaretli konu bölgesinin ortalama parlaklığı, iOS otomatiğinin verdiği sonuca göre artar ve konuda patlamış alan oluşmaz.
- **SC-005:** Işık sinyali (`dim`, `backlit`, `mixed`), etiketli kareler üzerinde ≥ %80 doğrulukla doğru durumu bulur.

Telefonda (iPhone 15) ölçülenler:
- **SC-006:** Kararın hesaplanması canlı görüntüyü 30 kare/sn'nin altına düşürmez.
- **SC-007:** Loş ortamda (`dim`) elde çekilen 20 karenin ≥ 18'i net çıkar (`sharpness = sharp`).
- **SC-008:** Kör karşılaştırmada, aynı sahneyi iOS Kamera uygulaması ve photoshape ile çekilmiş 10 zor durum çiftinde, değerlendiricilerin çoğunluğu en az 6 çiftte photoshape'i "daha iyi temel" olarak seçer.

## Elle test listesi

- [ ] Pencere önünde fincan (ters ışık)
- [ ] Akşam loş kafe, elde
- [ ] Sarı lamba altında beyaz tabak
- [ ] Pencere + lamba karışık ışık
- [ ] Lamba açılıp kapanırken canlı görüntünün davranışı

## Açık sorular

1. **Beyaz dengesinde bırakılacak sıcaklık:** Başlangıç için "yarısını düzelt" yaklaşımı uygun mu? Bunu test setinde ayarlamak, plan aşamasında bir görev olabilir. **2026-11-24:** Başlangıç değeri mired cinsinden %15 (`WhiteBalanceDecider.keptWarmth`). "Yarısı" fazla sıcak kalıyor, çünkü iOS çok sıcak ışıkta zaten biraz sıcaklık bırakıyor. Beyaz dengesi kilitlenmiyor: iOS otomatiği çalışmaya devam ediyor ve sıcaklığın bir kısmı görünüm katmanında geri veriliyor. Değer cihazda ve test setinde ayarlanacak.
2. **Gece modu:** Loş ortamda iOS'un kendi gece modu üçüncü taraf uygulamalara açık değil. Birden fazla kareyi birleştirerek gürültü azaltmak MVP kapsamında mı, yoksa spec 06 (seri çekim) ile mi gelmeli? Öneri: spec 06.
3. **Tarifin pozlamaya etkisi (FR-004):** MVP'de gerekli mi, yoksa tüm tarifler aynı temeli mi kullanmalı? Öneri: alan tanımlansın ama MVP tariflerinde boş kalsın.
4. **SC-008 değerlendiricileri:** Kim olacak? Yakın çevreden 5 kişi yeterli mi?
5. **MVP kapsamı — kapandı (2026-12-04, geliştiricinin kararı): daraltılmaz.** Geliştirilmiş özellikler olduğu gibi kalır. Önerinin metni kayıt için aşağıda.
   Öneri: Asıl değer önerisi örneğe göre yönlendirme (spec 04) ve renk eşleştirmedir (spec 03/05). Bu spec iPhone'un kendi otomatik pozlamasına göre daha az fark yaratabilir. Öneri: MVP'de kapsamı daraltmak, örneğin yalnızca bir tarif ya da örnek uygulanırken ek düzeltme yapmak; örneksiz çekimde iOS otomatiğine bırakmak.
   **Çelişki notu:** Bu öneri bugünkü durumla uyuşmuyor. 2026-11-22 cihaz denemesinden sonra bu spec bilerek güçlendirildi (FR-009..FR-012). Bunlar kodda var ve örneksiz çekimde de çalışıyor (konuya göre ölçme, parlak alan koruması, karışık ışıkta konuya göre beyaz dengesi). Daraltmak, uygulanmış davranışı kaldırmak demek. Karar geliştiricinin.
