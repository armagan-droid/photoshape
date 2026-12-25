# Spec 10 — Kişiyi yerleştirme ve doğru açı

> `/speckit.specify` girdisi. Sürüm: **v1**. Bağımlılık: 04 (iskelet, `CompositionGuide`, `PhoneTilt`, `GuidanceStabilizer`), 05 (örnek), 09 (işaretler, `GuidanceMark`, `FreeFraming`).
>
> **2026-12-09:** Geliştiricinin isteğiyle yazıldı. Sorun: fotoğrafı çekilen kişi nerede duracağını, çeken kişi de doğru açının ne olduğunu ve kişinin karede nerede olması gerektiğini bilmiyor. Örnek fotoğraf yalnızca örneği olana yardım ediyor. Bu spec kişinin (ya da en fazla 6 kişinin) duracağı yeri **çemberle**, telefonun yüksekliğini **yükseklik işaretiyle** gösterir; örnek varsa örnekten, yoksa profesyonel portre kurallarından.

**Durum (2026-12-09):** Uygulandı: `CompositionKit.Placement` (çemberler, yükseklik), `SubjectDetector.detectAll` (çok kişi, arka plan süzgeci), `GuidanceMark.spots` / `.height`, uygulamada çizim ve kameranın görüş açısı; test seti şemasına kişi alanları. SC-001, SC-002, SC-003 macOS'ta, SC-006 UI testlerinde geçiyor. SC-004 ve SC-005 kişili kareler yerelde etiketlenince ölçülecek (henüz yok). Elle test listesi telefonda bekliyor. Constitution 2.4.0 onaylandı (2026-12-09).

## Ne ve neden

Kişili fotoğrafta en sık iki hata vardır: kişi rastgele bir yerde durur (karenin ortasını boş bırakır ya da kenara sıkışır, ayakları kesilir) ve çeken kişi telefonu kendi göz hizasından, aşağı eğerek tutar (kişi kısa ve basık görünür). İkisi de çekenin bilmediği, ama bir bakışta gösterilebilen şeylerdir.

Ekranı yalnızca çeken görür. Çember, çekenin "biraz sola geç, bir adım geri" diye yönlendirmesi içindir; çekilen kişi onu görmez. Bu yüzden çember bir bakışta okunmalı: kişi içinde mi, değil mi.

**Spec 09 ile ilişkisi:** Spec 09 örneksiz modda "üçte bir gibi zevk kurallarını" bilerek dışarıda bıraktı. Bu spec kişi için bir istisna açar: profesyonel portre kuralları bir **hata** olarak değil, bir **öneri** olarak gösterilir (kesikli çember), ısrar etmez ve kullanıcı başka yerde çekerse sessizleşir. Nesne konuları (fincan, tabak) için spec 09 aynen geçerlidir.

Bilerek **yapılmayanlar:**
- Sahnenin derinliğini bilmeyi gerektiren öneriler: "duvardan iki adım uzaklaş", "ağaç başından çıkıyor". İleride derinlik verisiyle ayrı bir spec olabilir.
- Işığa göre yer önermek ("yüzünü pencereye dön"). Işık yönü 3B bilinmiyor; ters ışık yine spec 04'ün işaretiyle söylenir.
- Grupta kimin nerede duracağı (boy sırası, ön-arka sıra). Çemberler tek sıra çizilir.
- Otomatik çekim. Hepsi yerindeyken yalnızca "hazır" halkası görünür (Constitution II).

## İşaretler

Hepsi vurgu rengiyle ince çizgidir (spec 09 FR-004). Spec 09'un işaret listesine iki işaret eklenir:

| İşaret | Görünüş | Düzelince |
|---|---|---|
| **Yerleşim** (`spots`) | Her kişi için bir çember. Ayaklar karedeyse yere yatık bir elips, ayakların durması gereken yerde; değilse başın gelmesi gereken yerde bir halka. Örnekten gelen çember düz, kuraldan gelen çember **kesikli** çizgidir. Çemberin kenarında küçük bir çentik, örnekteki kişinin vücut yönünü gösterir (yalnızca örnekli modda). | Kişi çembere girince çember dolar (iç kısmı hafif boyanır). Hepsi dolunca işaret söner. |
| **Yükseklik** (`height`) | Kişinin yanında kısa dikey bir ray, kişinin boyu kadar: üstünde hedef eklemin (göz, göğüs ya da bel) hizasında sabit bir çentik ve telefonun şimdiki yüksekliğini gösteren bir nokta, aradaki yönde bir ok. Anlamı: "telefonu indir / kaldır". | Nokta çentiğe oturur, işaret söner; hafif titreşim. |

### Yerleşim işareti tek işarettir

En fazla 6 çemberden oluşan grup **tek bir işaret** sayılır: tek bir şey söyler ("kişiler buraya"). Aynı anda başka bir işaretle görünmez (Constitution 2.4.0, II).

## Çemberler nereden gelir

### Örnek varsa

1. Örnekteki her kişi için (en fazla 6) bir çember: ayakları görünüyorsa iki ayak bileğinin ortası, görünmüyorsa baş (burun ve boyun) noktası; ayrıca örnek kişinin boyu.
2. Çemberin büyüklüğü örnekteki kişinin boyundan gelir; elips genişliği yaklaşık omuz genişliğinin 1.6 katı, yüksekliği genişliğinin üçte biri. Böylece çember mesafeyi de söyler: kişi çemberine göre küçük kalıyorsa yaklaşmalıdır. Kişiler için spec 04'ün ayrı "yaklaş / geri çekil" ve "çevir" işaretleri yerleşim işaretine katılır, ayrıca gösterilmez.
3. Örnekte 6'dan fazla kişi varsa yerleşim işareti gösterilmez; spec 04'ün işaretleri en büyük kişiyle sürer.

### Örnek yoksa (öneri): profesyonel portre kuralları

**Karar (2026-12-09):** Örneksiz modda yer, profesyonel portre fotoğrafçılarının yerleşik kurallarına göre önerilir. Kurallar kadrajın sıklığına göre değişir; kadraj, karede görünen en alt ekleme göre üçe ayrılır:

| Kadraj | Nasıl anlaşılır | Yatay yer | Dikey yer |
|---|---|---|---|
| **Yakın** (baş ve omuzlar) | Dirsekler görünmüyor | Kameraya dönükse ortada; yana dönükse baktığı yönde boşluk kalacak üçte birde | Gözler üst üçte bir çizgisinde; baş üstünde %3–%8 pay |
| **Belden yukarı** | Kalça görünüyor, dizler görünmüyor | Yakın ile aynı | Gözler üst üçte bir çizgisinde; kesim belde ya da kalçada, eklemde değil (spec 09) |
| **Tam boy** | Ayak bilekleri görünüyor | **Dikey üçte bir çizgilerinden birinde**: yana dönükse baktığı yönde boşluk kalan tarafta, kameraya dönükse şimdi bulunduğu tarafa en yakın üçte birde (en az yer değiştirme) | Ayak çizgisi alt kenardan %4–%8 yukarıda; baş üstünde en az %5 pay (üst sınır uygulanmaz: geniş, çevresiyle çekilmiş tam boy portre bilerek küçüktür) |

Kuralların özü: kadraj ne kadar sıkıysa kişi o kadar ortaya, ne kadar genişse çevresiyle birlikte üçte bire yerleşir; bakış yönünde her zaman boşluk bırakılır; gözler üst üçte bir çizgisindedir; kadraj eklem yerinden kesmez.

**Grup (2–6 kişi):** Çemberler aynı yer çizgisinde, karenin ortasında, aralıksız bir sıra halinde çizilir (grup tek bir özne gibi ortalanır). Her çemberin genişliği grubun ortalama omuz genişliğinden gelir. Uçtaki çemberler kenardan en az %5 içeridedir; sığmıyorsa çemberler küçülür (yani "geri çekil" demektir).

Kişi zaten bu kurallara yakınsa (her çember dolu sayılıyorsa) işaret hiç çıkmaz.

## Kim hangi çembere

- Kişiler ve çemberler **soldan sağa** sıralanıp eşlenir. Mesafeye göre en iyi eşleşme daha doğru olurdu, ama iki kişi yan yana yürürken çemberler yer değiştirir; soldan sağa sıra kararlıdır ve çekenin söyleyeceği şeyle aynıdır ("soldaki biraz sola").
- Karede çemberden az kişi varsa eşleşmeyen çember boş kalır: "biri eksik".
- Çemberden fazla kişi varsa fazla kişiler yok sayılır (örnekte 2 kişi var, karede 3 kişi: en büyük 2 kişi eşlenir).
- **Arka plandaki insanlar** sayılmaz: boyu karedeki en büyük kişinin %40'ından küçük olan kişi ve 6'dan sonrası dışarıda kalır.

## Doğru açı (telefonun yüksekliği)

Profesyonel portre kuralı: telefon dik tutulur ve **yüksekliği kadraja göre** seçilir. Yukarıdan çekilen kişi kısa ve basık, bacakları kısa görünür; kural bunu önler. Çocuk ya da oturan kişi için kural onun vücuduna göre işler, yani telefon iner.

| Kadraj | Telefonun yüksekliği |
|---|---|
| Yakın (baş ve omuzlar) | Göz hizası |
| Belden yukarı | Göğüs hizası (omuz ile kalçanın ortasının üst yarısı) |
| Tam boy | Bel ile kalça arası |

**Ölçüm:** Telefon düz tutulduğunda kameranın yüksekliğindeki noktalar görüntüde ufuk çizgisinde görünür. Ufuk çizgisinin karedeki yeri telefonun eğiminden ve lensin görüş açısından hesaplanır: `y = 0.5 − tan(eğim) / (2·tan(dikey görüş açısı / 2))` (eğim aşağı doğru pozitif; dikey görüş açısı etkin lensten ve 4:5 kırpmadan). Kişinin iskeletinde bu çizginin hizasına düşen yer **telefonun kişiye göre yüksekliğidir**. Hedef eklem (göz, göğüs, bel) bu çizginin altındaysa "telefonu indir", üstündeyse "telefonu kaldır".

1. Hedefe uzaklık kişinin boyunun %8'inden azsa işaret çıkmaz; bir kez çıktıysa %5'e inene kadar kalır (titreme yok).
2. Telefon dikten 15°'den fazla aşağı ya da yukarı eğikse önce bu yükseklik işareti çıkar ("indir ve düz tut"); yükseklik doğruysa eğim zaten hedefe yakındır.
3. **Örneğin yüksekliği okunduysa (2026-12-25) hedef odur**, yukarıdaki tablo değil: aşağıdan çekilmiş örnekte telefon aşağı ister. Tepeden çekilmiş örnekte çıkmaz. Ayrıntı: "Örneğin kamera yüksekliği".
   Okunmadıysa eski kural sürer: örneğin açısı geçerlidir (spec 04 `PhoneTilt`); bu işaret yalnızca örneksiz modda ya da örnek `eye_level` ise çıkar. Örnek bilerek alttan ya da üstten çekilmişse ona uyulur.
4. Ufuk çizgisi kişinin üstünde ya da altında kalıyorsa (çok eğik tutuş) işaret yön olarak yine doğrudur; ray üstünde nokta rayın ucunda durur.

## Vücut yönü

- 2B iskeletten kabaca tahmin edilir: omuz genişliğinin gövde boyuna oranı ve burnun omuz ortasına göre kayması. Sonuç üç basamaklıdır: **önden**, **üç çeyrek** (sağa / sola), **yandan** (sağa / sola).
- Apple'ın 3B poz algılaması daha iyi tahmin verir ama tek kişiyle çalışır; tek kişide denenebilir (açık soru 3).
- Örnekli modda çemberin çentiği örnekteki yönü, ikinci küçük çentik canlı kişinin yönünü gösterir; aynı basamaktalarsa tek çentik kalır. Yön tutmuyorsa çember dolmaz.
- Örneksiz modda yön çizilmez (hangi yönün doğru olduğu zevktir); yalnızca kural 1'deki bakış payı için kullanılır.

## Öncelik

Spec 09'un tek işaret sırası genişler:

1. Yatık telefon, yere paralel değil (spec 09, 1–2), örnekli modda telefonun açısı (spec 04)
2. **Yükseklik**
3. Kişiyi kareye al (spec 04; hiç kişi yoksa ve örnekte kişi varsa)
4. **Yerleşim** (konum, mesafe, kişi sayısı, örnekli modda vücut yönü)
5. Poz (spec 04, en büyük kişi)
6. Eklem yerinden kesim (spec 09, 5)
7. Işık (spec 04)

## Kullanıcı senaryoları

### Hikâye 1 — Örnekteki yerde dur (P1)

1. **Verilen:** örnekte bir kişi tam boy, sağ üçte birde; canlı karede kişi ortada. **O zaman:** sağ üçte birde düz bir elips görünür; kişi içine girince dolar ve söner.
2. **Verilen:** canlı kişi çemberinden belirgin küçük. **O zaman:** çember kişiden büyük görünür; ayrı bir "yaklaş" işareti çıkmaz.
3. **Verilen:** örnekte kişi belden yukarı. **O zaman:** çember başın yerinde bir halkadır.

### Hikâye 2 — Grup (P1)

1. **Verilen:** örnekte 3 kişi, karede 3 kişi. **O zaman:** üç çember görünür, soldan sağa eşlenir; her biri sahibi girince dolar.
2. **Verilen:** karede 2 kişi. **O zaman:** bir çember boş kalır.
3. **Verilen:** örnekte 7 kişi. **O zaman:** yerleşim işareti yok.
4. **Verilen:** arkada uzakta yürüyen biri. **O zaman:** sayılmaz.

### Hikâye 3 — Örnek yokken öneri (P1)

1. **Verilen:** örnek yok, tek kişi tam boy, kameraya dönük, sol kenara sıkışmış, ayakları kesik. **O zaman:** sol üçte bir çizgisinde, ayakların sığacağı yerde kesikli bir elips görünür.
2. **Verilen:** tam boy kişi sola bakıyor. **O zaman:** çember sağ üçte birdedir.
3. **Verilen:** kullanıcı öneriye uymadan 8 sn çekmeye devam ediyor. **O zaman:** çember 20 sn gizlenir (spec 04 FR-008).
4. **Verilen:** üç kişi karede dağınık duruyor. **O zaman:** ortada bitişik üç kesikli çember görünür.
5. **Verilen:** belden yukarı, kameraya dönük kişi sağa kaymış, gözleri karenin ortasında. **O zaman:** ortada, gözlerin üst üçte bire geleceği yerde kesikli bir halka görünür.

### Hikâye 4 — Telefonun yüksekliği (P1)

1. **Verilen:** örnek yok, kişi ayakta tam boy, telefon dik ve çekenin göz hizasında (ufuk çizgisi kişinin başında). **O zaman:** yükseklik işareti "indir" yönünde çıkar; hedef bel ile kalça arası. Çeken telefonu bel hizasına indirince söner.
2. **Verilen:** yakın portre, telefon kişinin göz hizasında. **O zaman:** işaret yok.
3. **Verilen:** çocuk, belden yukarı, telefon yetişkin göğüs hizasında. **O zaman:** "indir"; çeken çömelince söner.
4. **Verilen:** örnek tepeden çekilmiş. **O zaman:** yükseklik işareti çıkmaz; spec 04'ün açı işareti geçerlidir.

### Hikâye 5 — Vücut yönü (P2)

1. **Verilen:** örnekte kişi üç çeyrek sağa dönük, canlı kişi önden. **O zaman:** çemberde iki çentik görünür; kişi dönünce tek çentik kalır ve çember dolar.

### Hikâye 6 — Hepsi yerinde (P2)

1. **Verilen:** bütün çemberler dolu ve başka işaret yok. **O zaman:** deklanşör çevresinde tam halka ve hafif titreşim (spec 09 Hikâye 6).

## Uç durumlar

- İskelet bulunamazsa (kişi çok küçük, karanlık) yerleşim ve yükseklik işaretleri çıkmaz.
- Hareket verisi yoksa yükseklik işareti çıkmaz (ufuk çizgisi hesaplanamaz).
- Çember karenin dışına düşecekse (örneği tutturmak için kişinin kadraj dışında durması gerekiyorsa) çember kare içine kırpılır ve kenar şeridiyle (spec 09 işaret 3) birleşmez.
- Kişiler çemberler arasında yer değiştirirse eşleşme soldan sağa sıraya göre yeniden kurulur. Çemberin dolu/boş durumu eşikte titremez: dolan çember ancak 1.3 kat dışına çıkılınca boşalır.
- Çember dolu sayılma: ayak noktası (ya da baş noktası) çember içinde ve kişinin boyu çemberin boyunun %80–%125'i arasında. Dolduktan sonra boşalma eşiği 1.3 kat geniştir.
- Örnek kartı açıkken ve basılı tutarak karşılaştırmada işaretler görünmez (spec 09).
- Ön kamera bu spec'te yoktur; sonra ayrı bir spec'te ele alınır (açık soru 2).

## Fonksiyonel gereksinimler

- **FR-001:** Karar bir beyin modülüdür: CompositionKit `Placement`. Girdi: canlı kişiler (en fazla 6 `Subject`, iskeletli), örnek kişiler (varsa), yerçekimi vektörü. Girdi ayrıca etkin lensin dikey görüş açısı. Çıktı: tek `GuidanceInstruction` (`place.spots` ya da `place.height`) ya da nil. macOS'ta test edilir.
- **FR-002:** `GuidanceMark`'a iki durum eklenir: `spots([Spot])` (`Spot`: merkez, büyüklük, tür `feet`/`head`, `suggested`, `filled`, isteğe bağlı örnek yönü ve canlı yön) ve `height(x:top:bottom:current:target:)` (kişinin yanındaki ray, telefonun yüksekliği ve hedef eklemin yüksekliği, kare koordinatlarında). Geometri beyinde hesaplanır, arayüz yalnızca çizer.
- **FR-003:** Kişi algılama birden fazla kişi döndürür (Apple Vision `VNDetectHumanBodyPoseRequest`, en fazla 6, arka plan filtresiyle). Tek kişili akışlar (spec 04 poz, spec 08 benzerlik) en büyük kişiyi kullanmaya devam eder. Analiz önizlemeyi beklemez; ek maliyet telefonda ölçülür (bütçe: analiz döngüsü 30 ms'yi geçmez, iPhone 17'de).
- **FR-004:** Eşikler (±25° yön, kadraj sınıfı, %3–%8 ve %5–%12 baş payı, %4–%8 ayak payı, %40 arka plan, %8 / %5 yükseklik, 15° eğim, %80–%125 boy, 1.3 kat boşalma) tek bir yerde sabittir ve test setiyle ayarlanır (spec 09 FR-005).
- **FR-005:** VoiceOver cümleleri (en fazla 6 kelime, iki dilde): `guide.place.here` ("Kişi işaretli yere geçsin" / "Move into the marked spot"), `guide.place.missing` ("Bir kişi eksik" / "Someone is missing"), `guide.place.turn` ("Örnekteki gibi dön" / "Turn like the example"), `guide.height.lower` ("Telefonu biraz indir" / "Hold the phone lower"), `guide.height.raise` ("Telefonu biraz kaldır" / "Hold the phone higher").
- **FR-006:** Stabilizer yerleşim işaretini türüyle tanır; çemberler her karede yumuşak kayar, sayıları değişince yeniden çizilir (spec 09 FR-003).

## Test seti

Kişili kareler gerekir. `specs/00-test-seti.md`'ye isteğe bağlı alanlar eklenmesi önerilir (onaylanırsa oraya yazılır):

| Alan | Değerler | Açıklama |
|---|---|---|
| `people_count` | 0 ve üstü tam sayı | Karedeki ana kişi sayısı (arka plan hariç); 6'dan fazlası kalabalık sayılır |
| `people_feet` | nokta listesi `x`, `y` | Her kişinin ayak ortası; ayaklar görünmüyorsa boş |
| `camera_height` | `above`, `right`, `below` | Telefon, kadraja göre doğru yüksekliğin (göz / göğüs / bel) üstünde mi, doğru mu, altında mı |

Gereken en az kare: tek kişi 10, 2–3 kişi 6, 4–6 kişi 4; `camera_height = above` ve doğru yükseklik çiftleri 5.

**Karar (2026-12-09):** Kişili kareler geliştiricinin telefonunda ve Mac'te yerel kalır; **depoya girmez** (depo herkese açık). Ölçüm yerelde çalışır; depoya yalnızca ölçüm sonuçları ve bu alanların şeması girer. Kişili kare yoksa SC-004 ve SC-005 atlanır, raporlanır.

## Başarı kriterleri

- **SC-001 (sentetik):** Sentetik iskeletlerle: örnekteki her kişi için doğru yerde ve boyda bir çember; 7 kişide işaret yok; arka plan kişisi sayılmaz; soldan sağa eşleşme kişiler yer değiştirince doğru kurulur.
- **SC-002 (sentetik):** Örneksiz kurallar: yakın ve belden yukarı kadrajda kameraya dönük kişi ortada, gözler üst üçte birde; tam boyda kişi en yakın üçte birde; yana dönükte bakış payı doğru tarafta; grupta çemberler bitişik, ortalı ve kenardan içeride; kurallara uyan karede işaret yok.
- **SC-003 (sentetik):** Yükseklik: ufuk çizgisi formülü bilinen eğim ve görüş açısıyla doğru; kadraj sınıfı ve hedef eklem doğru; eğim ve iskelet dizilerinde doğru yön %100, eşik çevresinde titremez; tepeden örnekte çıkmaz.
- **SC-004 (test seti, yerel):** `camera_height = above` karelerde "indir" en az %80, `right` karelerde herhangi bir yükseklik işareti en fazla %15 (kayıtlı eğimle; eğimi olmayan kare atlanır). `people_count` olan karelerde algılanan kişi sayısı en az %80 doğru. 10'ar kare olunca zorunlu olur.
- **SC-005 (test seti, yerel):** Kişili `composition = good` karelerde örneksiz yerleşim işareti en fazla %20 çıkar (öneri iyi kareye karışmaz).
- **SC-006 (UI testi):** Örnekli modda iki kişilik örnekte iki çember görünür ve VoiceOver etiketi doğrudur; örneksiz modda sabit eğimle yükseklik işareti görünür.

## Elle test listesi

- [ ] Tek kişi, örnekle: çembere girince dolup sönüyor mu
- [ ] İki-üç kişi, örnekle: doğru kişi doğru çemberde mi, yer değiştirince karışıyor mu
- [ ] Örneksiz tek kişi: kesikli çember mantıklı yerde mi, 8 sn sonra susuyor mu
- [ ] Ayakta yetişkini tam boy, telefon göz hizasında: "indir", bel hizasında söner
- [ ] Yakın portre göz hizasında: işaret yok
- [ ] Çocuğu belden yukarı çekerken "indir", çömelince söner
- [ ] Arkadan geçen insanlar çember almıyor mu
- [ ] Altı kişide kamera akıcı mı (spec 09 sonrası hız)
- [ ] Parlak zeminde kesikli çizgi okunuyor mu

## Constitution 2.4.0 (onaylandı, 2026-12-09)

- **II:** "Aynı anda tek işaret görünür" kuralına ekleme: en fazla 6 kişinin duracağı yeri gösteren çember grubu tek işaret sayılır (yerleşim işareti, spec 10).
- **II:** Örneksiz modda kişi yerleşimi ve telefonun yüksekliği için profesyonel portre kurallarına göre **öneri** gösterilebilir. Öneri bir hata işaretinden görünüşüyle ayrılır (kesikli), ısrar etmez (spec 04 FR-008) ve kullanıcı uymadan çekebilir. Nesne konularında örneksiz mod yalnızca hataları gösterir (spec 09).
- **Gerekçe:** Kişi çekiminde çeken ve çekilen nerede durulacağını bilmiyor; ürünün vaadi "fotoğraftan anlamayan biri iyi fotoğraf çeker" ise örneksiz modda da yer göstermek gerekir. Çekim kontrolleri listesi değişmez; işaretler kontrol değildir.

## Açık sorular

**Kapatılanlar (geliştiricinin kararları, 2026-12-09):**
1. Örneksiz modda kişinin yeri: **profesyonel portre kurallarına göre** ("Örnek yoksa" tablosu ve "Doğru açı" tablosu).
2. Ön kamera: **ayrı bir spec, sonra.**
3. Vücut yönü: **önce 2B tahmin**; test setinde yön doğruluğu %70'in altında kalırsa tek kişide Apple'ın 3B poz algılaması denenir.
4. Kişili test kareleri: **telefonda ve yerelde kalır, depoya girmez**; alanlar spec 00 şemasına eklenir.

## Örneğin kamera yüksekliği: Mac'te deneme (2026-12-25)

Amaç: yükseklik işaretini profesyonel kurala göre değil **örneğin gerçek açısına** göre vermek. Örnekte ufkun karedeki yeri (0 = üst, 1 = alt) bilinirse, kişinin o hizaya düşen yeri örnekteki telefonun yüksekliğidir ("Ölçüm" formülünün tersi). Uygulamaya bağlanmadı.

| Fotoğraf | Gözle ufuk (yaklaşık) | GeoCalib | Derinlik modelinden zemin |
|---|---|---|---|
| 04 sahil | 0,39 | 0,40 | 0,45 |
| 05 sokak | 0,70 | 0,66 | 0,70 |
| 08 yürüyen | 0,44 | 0,39 | 0,48 |
| 09 iki kişi | 0,39 | 0,39 | 0,40 |
| 11 oturan, ters ışık | görünmüyor* | 0,85 | 0,60 |

\* Düzeltme (2026-12-25): önce 0,88 yazılmıştı; orası büyük olasılıkla kadının oturduğu duvarın kenarı. Gerçek ufuk görünmediği için bu fotoğraf hiçbir yöntem için kanıt sayılmaz.

- **GeoCalib:** Dış mekânda iyi. Tepeden çekilen masayı 36° okuyor, şapkalı pencere fotoğrafında yanılıyor ve kendi belirsizlik değeri bu hataları ayırmıyor. 8° sanal eğmeyi kişili dış mekân fotoğraflarında 6–17° okudu. 29 milyon parametre (Float16 ile yaklaşık 58 MB daha); iPhone'a çevrilmesi denenmedi.
- **Derinlik modelinden zemin:** Zemine düzlem oturtulur, uzaklığın sonsuza gittiği satır ufuktur. Ek boyut yok (spec 04 "Taslak" 8'deki model). Zemin görünmüyorsa (yakın portre, masa) kullanılamaz.
- **Karar için eksik (aşağıdaki ikinci ölçümle tamamlandı):** Beş fotoğraf yetmez. Ufku gözle işaretlenmiş 20–30 kişili dış mekân fotoğrafında ölçülmeli; işaret ancak "indir / kaldır / iyi" kararı en az %75 doğruysa bağlanır.

### İkinci ölçüm: 23 yeni fotoğraf (2026-12-25)

CC0 / kamu malı filtresiyle bulunan 23 kişili dış mekân fotoğrafı (depoya girmedi). Ufuk, yöntemler çalıştırılmadan önce gözle işaretlendi; kabul kuralları da önceden sabitlendi: sonuç ayna ve %10 kırpmada en çok 0,05 oynar; derinlikte alt yarının en az %50'si zemin düzlemine oturur; kaçış noktasında tepe, ikinci adayın en az 1,45 katıdır.

"Doğru karar": canlı telefon, doğru yüksekliğin yarım kişi boyu altından yarım kişi boyu üstüne kadar gezdirilir; "indir / kaldır / iyi" (eşik 0,08 kişi boyu) kararının gerçek ufukla aynı çıktığı pay.

| Yöntem | Kabul edilen | Doğru karar | Ters ok | Ortanca hata (kişi boyu) |
|---|---|---|---|---|
| Kaçış noktası | 6 / 23 | %86 | %0 | 0,03 |
| **Derinlik modelinden zemin** | **17 / 23** | **%82** (%95 aralık: 75–88) | %2 | 0,07 |
| Önce kaçış noktası, yoksa derinlik | 19 / 23 | %83 | %2 | 0,06 |
| Karşılaştırma: hep aynı yükseklik (ortanca) | 23 / 23 | %72 | %8 | 0,15 |

- **En az %75 koşulu tuttu**, ama aralığın alt ucu sınırda. En büyük hata yere yakın çekilen koşucu (0,84 yerine 0,64).
- **Kaçış noktası az şey katıyor:** yalnızca 2 fotoğraf ekliyor ve derinlik ikisinde de en az onun kadar yakın. Tek yöntem (derinlik) yeterli ve daha basit.
- **Susması gereken 24 fotoğraf** (masa, yakın portre, zemini görünmeyen): derinlik 22'sinde sustu; yanlış kabul: tepeden çekilen sokak ve şehir önünde yakın silüet. Kaçış noktası 23'ünde sustu; kabul ettiği köprü fotoğrafının doğru cevabı bilinmiyor.
- **Sınırlar:** Ufku gözle seçilebilen fotoğraflar seçildi; işaretlemeyi tek göz yaptı; canlı telefon benzetimdir. 

### Uygulama (onaylandı ve bağlandı, 2026-12-25)

- **Okuma:** `ExampleHorizon`, örnek eklenince bir kez ve telefonda çalışır; kabul kuralları ölçümdekiyle aynı. Yalnızca iskeleti görünen kişili örnekte okunur. Eski örnekler ilk kullanımda küçük resimden okunur. Sonuç `Reference.horizon` olarak saklanır.
- **Hedef:** Örnekte ufkun gövdeyi (boyun–kalça) kestiği yer, canlı kişinin gövdesine taşınır. Kişinin uzaklığı, lens ve telefonun eğimi sonucu değiştirmez.
- **Susar:** ufuk okunamadıysa ve örnek `eye_level` değilse; iki kişiden birinde boyun ya da kalça görünmüyorsa; gövde yaklaşık 35°'den fazla eğikse; yükseklik kişinin boyunun 1,4 katından fazlaysa (elle tutulamaz); örnek tepeden çekilmişse.
- **Kart:** bacak oranından okunan yükseklik ölçümle çelişiyorsa kartta yazılmaz.
- **Uçtan uca ölçüm (aynı 23 fotoğraf, gerçek iskeletle):** 14 fotoğrafta ok çıktı, doğru karar %85, ters ok %3. Tek büyük hata öne eğilmiş koşucuydu. Eğik gövde kuralı **bu hata görüldükten sonra** eklendi; onunla 13 fotoğraf, %89, ters ok %0. Bu ikinci sayı bağımsız bir kanıt değildir.
- **Telefonda bekleyen denemeler:** örnekle aynı yüksekliğe gelince işaret sönüyor mu; aşağıdan çekilmiş örnekte "indir" diyor mu; yakın portrede susuyor mu; okuma süresi (Tanılama'da "example horizon").
