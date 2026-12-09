# Spec 10 — Kişiyi yerleştirme ve doğru açı

> `/speckit.specify` girdisi. Sürüm: **v1**. Bağımlılık: 04 (iskelet, `CompositionGuide`, `PhoneTilt`, `GuidanceStabilizer`), 05 (örnek), 09 (işaretler, `GuidanceMark`, `FreeFraming`).
>
> **2026-12-09:** Geliştiricinin isteğiyle yazıldı. Sorun: fotoğrafı çekilen kişi nerede duracağını, çeken kişi de doğru açının ne olduğunu ve kişinin karede nerede olması gerektiğini bilmiyor. Örnek fotoğraf yalnızca örneği olana yardım ediyor. Bu spec kişinin (ya da en fazla 6 kişinin) duracağı yeri **çemberle**, telefonun yüksekliğini **göz hizası işaretiyle** gösterir; örnek varsa örnekten, yoksa birkaç sağlam kuraldan.

**Durum (2026-12-09):** Taslak. Constitution 2.4.0 önerisi (aşağıda) geliştiricinin onayını bekliyor; onaydan önce kod yazılmaz.

## Ne ve neden

Kişili fotoğrafta en sık iki hata vardır: kişi rastgele bir yerde durur (karenin ortasını boş bırakır ya da kenara sıkışır, ayakları kesilir) ve çeken kişi telefonu kendi göz hizasından, aşağı eğerek tutar (kişi kısa ve basık görünür). İkisi de çekenin bilmediği, ama bir bakışta gösterilebilen şeylerdir.

Ekranı yalnızca çeken görür. Çember, çekenin "biraz sola geç, bir adım geri" diye yönlendirmesi içindir; çekilen kişi onu görmez. Bu yüzden çember bir bakışta okunmalı: kişi içinde mi, değil mi.

**Spec 09 ile ilişkisi:** Spec 09 örneksiz modda "üçte bir gibi zevk kurallarını" bilerek dışarıda bıraktı. Bu spec kişi için bir istisna açar: kural bir **hata** olarak değil, bir **öneri** olarak gösterilir (kesikli çember), ısrar etmez ve kullanıcı başka yerde çekerse sessizleşir. Nesne konuları (fincan, tabak) için spec 09 aynen geçerlidir.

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
| **Göz hizası** (`eyeLevel`) | Karenin sağ kenarında kısa dikey bir ray: üstünde sabit bir hedef çentiği (kişinin gözlerinin olması gereken yükseklik) ve gözlerin şimdiki yüksekliğini gösteren bir nokta, aradaki yönde bir ok. Anlamı: "telefonu indir / kaldır". | Nokta çentiğe oturur, işaret söner; hafif titreşim. |

### Yerleşim işareti tek işarettir

En fazla 6 çemberden oluşan grup **tek bir işaret** sayılır: tek bir şey söyler ("kişiler buraya"). Aynı anda başka bir işaretle görünmez. Bu, Constitution II'deki "aynı anda tek işaret" kuralının yorumudur ve 2.4.0 önerisinde yazılı hale gelir.

## Çemberler nereden gelir

### Örnek varsa

1. Örnekteki her kişi için (en fazla 6) bir çember: ayakları görünüyorsa iki ayak bileğinin ortası, görünmüyorsa baş (burun ve boyun) noktası; ayrıca örnek kişinin boyu.
2. Çemberin büyüklüğü örnekteki kişinin boyundan gelir; elips genişliği yaklaşık omuz genişliğinin 1.6 katı, yüksekliği genişliğinin üçte biri. Böylece çember mesafeyi de söyler: kişi çemberine göre küçük kalıyorsa yaklaşmalıdır. Kişiler için spec 04'ün ayrı "yaklaş / geri çekil" ve "çevir" işaretleri yerleşim işaretine katılır, ayrıca gösterilmez.
3. Örnekte 6'dan fazla kişi varsa yerleşim işareti gösterilmez; spec 04'ün işaretleri en büyük kişiyle sürer.

### Örnek yoksa (öneri)

Kural az ve sağlamdır; her biri bir eşikle test edilir:

1. **Yatay yer:** Kişi kameraya dönükse (vücut yönü ±25° içinde) çember ortadadır. Belirgin biçimde bir yana dönükse çember **baktığı tarafın karşısındaki** üçte bir çizgisine konur; baktığı yönde boşluk kalır.
2. **Dikey yer, tam boy:** Ayaklar karedeyse ayak çizgisi alt kenardan kare boyunun %4–%8'i yukarıda; baş üstünde %5–%12 boşluk kalacak boyda. Çember bu boy için gereken yerde ve büyüklükte çizilir.
3. **Dikey yer, belden yukarı:** Ayaklar görünmüyorsa gözlerin hedefi üst üçte bir çizgisidir; çember başın gelmesi gereken yerde bir halkadır.
4. **Grup (2–6 kişi):** Çemberler aynı yer çizgisinde, ortalanmış, aralıksız bir sıra halinde çizilir. Her çemberin genişliği grubun ortalama omuz genişliğinden gelir. Uçtaki çemberler kenardan en az %5 içeridedir; sığmıyorsa çemberler küçülür (yani "geri çekil" demektir).
5. Kişi zaten bu kurallara yakınsa (her çember dolu sayılıyorsa) işaret hiç çıkmaz.

## Kim hangi çembere

- Kişiler ve çemberler **soldan sağa** sıralanıp eşlenir. Mesafeye göre en iyi eşleşme daha doğru olurdu, ama iki kişi yan yana yürürken çemberler yer değiştirir; soldan sağa sıra kararlıdır ve çekenin söyleyeceği şeyle aynıdır ("soldaki biraz sola").
- Karede çemberden az kişi varsa eşleşmeyen çember boş kalır: "biri eksik".
- Çemberden fazla kişi varsa fazla kişiler yok sayılır (örnekte 2 kişi var, karede 3 kişi: en büyük 2 kişi eşlenir).
- **Arka plandaki insanlar** sayılmaz: boyu karedeki en büyük kişinin %40'ından küçük olan kişi ve 6'dan sonrası dışarıda kalır.

## Doğru açı (göz hizası)

Kişi çekiminde telefon kişinin göz hizasında ve dik tutulur. Yukarıdan çekilen yetişkin kısa görünür; bir çocuk ya da oturan kişi için telefon onun göz hizasına iner.

1. Ölçülenler: telefonun eğimi (`PhoneTilt.downwardAngle`) ve en büyük kişinin gözlerinin (burun noktası) karedeki yüksekliği.
2. **Telefon aşağı eğik** (dikten 15°'den fazla aşağı bakıyor) ve kişi ayakta, tam boy görünüyorsa çeken yukarıdan bakıyordur: göz hizası işareti "telefonu indir" yönünde çıkar.
3. **Telefon dik** (±10°) ama gözler karenin alt yarısında ve kişi tam boy görünüyorsa kişi çekenden kısadır (çocuk, oturan): işaret "telefonu indir" yönünde çıkar; hedef gözlerin üst üçte bire gelmesidir.
4. **Telefon yukarı eğik** (dikten 15°'den fazla yukarı) ve kişi tam boyda: "telefonu kaldır".
5. Örnek varsa örneğin açısı geçerlidir (spec 04 `PhoneTilt`); bu işaret yalnızca örneksiz modda ya da örnek `eye_level` ise çıkar. Örnek bilerek alttan ya da üstten çekilmişse ona uyulur.

## Vücut yönü

- 2B iskeletten kabaca tahmin edilir: omuz genişliğinin gövde boyuna oranı ve burnun omuz ortasına göre kayması. Sonuç üç basamaklıdır: **önden**, **üç çeyrek** (sağa / sola), **yandan** (sağa / sola).
- Apple'ın 3B poz algılaması daha iyi tahmin verir ama tek kişiyle çalışır; tek kişide denenebilir (açık soru 3).
- Örnekli modda çemberin çentiği örnekteki yönü, ikinci küçük çentik canlı kişinin yönünü gösterir; aynı basamaktalarsa tek çentik kalır. Yön tutmuyorsa çember dolmaz.
- Örneksiz modda yön çizilmez (hangi yönün doğru olduğu zevktir); yalnızca kural 1'deki bakış payı için kullanılır.

## Öncelik

Spec 09'un tek işaret sırası genişler:

1. Yatık telefon, yere paralel değil (spec 09, 1–2), örnekli modda telefonun açısı (spec 04)
2. **Göz hizası**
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

1. **Verilen:** örnek yok, tek kişi kameraya dönük, karenin solunda sıkışmış, ayakları kesik. **O zaman:** ortada, ayakların sığacağı yerde kesikli bir elips görünür.
2. **Verilen:** kişi sola bakıyor. **O zaman:** çember sağ üçte birdedir.
3. **Verilen:** kullanıcı öneriye uymadan 8 sn çekmeye devam ediyor. **O zaman:** çember 20 sn gizlenir (spec 04 FR-008).
4. **Verilen:** üç kişi karede dağınık duruyor. **O zaman:** ortada bitişik üç kesikli çember görünür.

### Hikâye 4 — Göz hizası (P1)

1. **Verilen:** örnek yok, kişi ayakta tam boy, telefon 25° aşağı eğik. **O zaman:** göz hizası işareti "indir" yönünde çıkar.
2. **Verilen:** telefon dik, bir çocuğun gözleri karenin alt yarısında. **O zaman:** işaret "indir" yönünde çıkar; çeken çömelince söner.
3. **Verilen:** örnek tepeden çekilmiş. **O zaman:** göz hizası işareti çıkmaz; spec 04'ün açı işareti geçerlidir.

### Hikâye 5 — Vücut yönü (P2)

1. **Verilen:** örnekte kişi üç çeyrek sağa dönük, canlı kişi önden. **O zaman:** çemberde iki çentik görünür; kişi dönünce tek çentik kalır ve çember dolar.

### Hikâye 6 — Hepsi yerinde (P2)

1. **Verilen:** bütün çemberler dolu ve başka işaret yok. **O zaman:** deklanşör çevresinde tam halka ve hafif titreşim (spec 09 Hikâye 6).

## Uç durumlar

- İskelet bulunamazsa (kişi çok küçük, karanlık) yerleşim ve göz hizası işaretleri çıkmaz.
- Çember karenin dışına düşecekse (örneği tutturmak için kişinin kadraj dışında durması gerekiyorsa) çember kare içine kırpılır ve kenar şeridiyle (spec 09 işaret 3) birleşmez.
- Kişiler çemberler arasında yer değiştirirse eşleşme soldan sağa sıraya göre yeniden kurulur; bir çemberin dolu/boş durumu 0.5 sn içinde değişmez (titremez).
- Çember dolu sayılma: ayak noktası (ya da baş noktası) çember içinde ve kişinin boyu çemberin boyunun %80–%125'i arasında. Dolduktan sonra boşalma eşiği 1.3 kat geniştir.
- Örnek kartı açıkken ve basılı tutarak karşılaştırmada işaretler görünmez (spec 09).
- Ön kamera bu spec'te yoktur (açık soru 2).

## Fonksiyonel gereksinimler

- **FR-001:** Karar bir beyin modülüdür: CompositionKit `Placement`. Girdi: canlı kişiler (en fazla 6 `Subject`, iskeletli), örnek kişiler (varsa), yerçekimi vektörü. Çıktı: tek `GuidanceInstruction` (`place.spots` ya da `place.eyeLevel`) ya da nil. macOS'ta test edilir.
- **FR-002:** `GuidanceMark`'a iki durum eklenir: `spots([Spot])` (`Spot`: merkez, büyüklük, tür `feet`/`head`, `suggested`, `filled`, isteğe bağlı örnek yönü ve canlı yön) ve `eyeLevel(current:target:)`. Geometri beyinde hesaplanır, arayüz yalnızca çizer.
- **FR-003:** Kişi algılama birden fazla kişi döndürür (Apple Vision `VNDetectHumanBodyPoseRequest`, en fazla 6, arka plan filtresiyle). Tek kişili akışlar (spec 04 poz, spec 08 benzerlik) en büyük kişiyi kullanmaya devam eder. Analiz önizlemeyi beklemez; ek maliyet telefonda ölçülür (bütçe: analiz döngüsü 30 ms'yi geçmez, iPhone 17'de).
- **FR-004:** Eşikler (±25° yön, %4–%8 ayak payı, %5–%12 baş payı, %40 arka plan, 15° / ±10° eğim, %80–%125 boy, 1.3 kat boşalma) tek bir yerde sabittir ve test setiyle ayarlanır (spec 09 FR-005).
- **FR-005:** VoiceOver cümleleri (en fazla 6 kelime, iki dilde): `guide.place.here` ("Kişi işaretli yere geçsin" / "Move into the marked spot"), `guide.place.missing` ("Bir kişi eksik" / "Someone is missing"), `guide.place.turn` ("Örnekteki gibi dön" / "Turn like the example"), `guide.eye.lower` ("Telefonu göz hizasına indir" / "Lower phone to eye level"), `guide.eye.raise` ("Telefonu göz hizasına kaldır" / "Raise phone to eye level").
- **FR-006:** Stabilizer yerleşim işaretini türüyle tanır; çemberler her karede yumuşak kayar, sayıları değişince yeniden çizilir (spec 09 FR-003).

## Test seti

Kişili kareler gerekir. `specs/00-test-seti.md`'ye isteğe bağlı alanlar eklenmesi önerilir (onaylanırsa oraya yazılır):

| Alan | Değerler | Açıklama |
|---|---|---|
| `people_count` | 0–6, ya da `many` | Karedeki ana kişi sayısı (arka plan hariç) |
| `people_feet` | nokta listesi `x`, `y` | Her kişinin ayak ortası; ayaklar görünmüyorsa boş |
| `camera_height` | `above`, `eye`, `below` | Telefon kişinin gözüne göre nerede |

Gereken en az kare: tek kişi 10, 2–3 kişi 6, 4–6 kişi 4; `camera_height = above` ve `eye` çiftleri 5. **Depo herkese açıktır:** yüzü görünen kişili kareler izin alınmadan depoya konmaz; ölçüm yerelde çalışır, depoya yalnızca sonuçlar girer.

## Başarı kriterleri

- **SC-001 (sentetik):** Sentetik iskeletlerle: örnekteki her kişi için doğru yerde ve boyda bir çember; 7 kişide işaret yok; arka plan kişisi sayılmaz; soldan sağa eşleşme kişiler yer değiştirince doğru kurulur.
- **SC-002 (sentetik):** Örneksiz kurallar: kameraya dönük tek kişide çember ortada; yana dönükte bakış payı doğru tarafta; grupta çemberler bitişik, ortalı ve kenardan içeride; kurallara uyan karede işaret yok.
- **SC-003 (sentetik):** Göz hizası: eğim ve göz yüksekliği dizilerinde doğru yön %100, eşik çevresinde titremez; tepeden örnekte çıkmaz.
- **SC-004 (test seti):** `camera_height = above` karelerde "indir" en az %80, `eye` karelerde herhangi bir göz hizası işareti en fazla %15. `people_count` olan karelerde algılanan kişi sayısı en az %80 doğru. 10'ar kare olunca zorunlu olur.
- **SC-005 (test seti):** Kişili `composition = good` karelerde örneksiz yerleşim işareti en fazla %20 çıkar (öneri iyi kareye karışmaz).
- **SC-006 (UI testi):** Örnekli modda iki kişilik örnekte iki çember görünür ve VoiceOver etiketi doğrudur; örneksiz modda sabit eğimle göz hizası işareti görünür.

## Elle test listesi

- [ ] Tek kişi, örnekle: çembere girince dolup sönüyor mu
- [ ] İki-üç kişi, örnekle: doğru kişi doğru çemberde mi, yer değiştirince karışıyor mu
- [ ] Örneksiz tek kişi: kesikli çember mantıklı yerde mi, 8 sn sonra susuyor mu
- [ ] Ayakta yetişkini yukarıdan çekince "indir", çocuğu dik telefonla çekince "indir"
- [ ] Arkadan geçen insanlar çember almıyor mu
- [ ] Altı kişide kamera akıcı mı (spec 09 sonrası hız)
- [ ] Parlak zeminde kesikli çizgi okunuyor mu

## Constitution 2.4.0 önerisi (onay bekliyor)

- **II:** "Aynı anda tek işaret görünür" kuralına ekleme: en fazla 6 kişinin duracağı yeri gösteren çember grubu tek işaret sayılır (yerleşim işareti, spec 10).
- **II:** Örneksiz modda kişi yerleşimi ve telefonun göz hizası için **öneri** gösterilebilir. Öneri bir hata işaretinden görünüşüyle ayrılır (kesikli), ısrar etmez (spec 04 FR-008) ve kullanıcı uymadan çekebilir. Nesne konularında örneksiz mod yalnızca hataları gösterir (spec 09).
- **Gerekçe:** Kişi çekiminde çeken ve çekilen nerede durulacağını bilmiyor; ürünün vaadi "fotoğraftan anlamayan biri iyi fotoğraf çeker" ise örneksiz modda da yer göstermek gerekir. Çekim kontrolleri listesi değişmez; işaretler kontrol değildir.

## Açık sorular

1. Örneksiz modda kameraya dönük tek kişi ortada mı, üçte birde mi? Öneri: ortada (4:5 dikey portrede ortalanmış kişi çoğu zaman doğrudur; üçte bir yalnızca bakış yönü varsa).
2. Ön kamera (selfie): çekilen kişi ekranı gördüğü için çember en doğrudan orada işe yarar. Uygulamada ön kamera yok; bu spec'e mi girmeli, ayrı bir spec mi? Öneri: ayrı spec, sonra.
3. Vücut yönü için tek kişide Apple'ın 3B poz algılaması kullanılsın mı? Öneri: önce 2B tahmin; test setinde yön doğruluğu %70'in altında kalırsa tek kişide 3B denenir.
4. Test seti alanları (`people_count`, `people_feet`, `camera_height`) spec 00'a eklensin mi?
