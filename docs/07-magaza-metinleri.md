# Arrowtile — Mağaza metinleri (Google Play, 8 dil)

**Durum (30 Kasım 2026):** Sahip onaylı yeni Türkçe ana metin (1.2.0 sonrası oyunla uyumlu: 250 bölüm × 20 seviye, 5/5/5/5 kademe, tahta 28x45'e kadar). **8 dilin hepsi 1.3.0 ile birlikte yayına girer** (sahip kararı); o zamana kadar Play'deki eski metin kalır. es/pt/ru/id sayfaları 1.3.0'dan önce AÇILMAZ (oyun o dillerde değil).

Kaynak: tr/en/de/ar uzun metinler `game/js/i18n.js` (`store.*`) içinde de var; `node tools/validate-i18n.js` sınırları denetler (başlık ≤ 30, kısa ≤ 80, uzun ≤ 4000). es/pt/ru/id yalnızca bu belgede (web önizlemesi 4 dilde). Play'e metinler sahip tarafından Play Console'dan girilir.

Oyun terimleri: 1.3.0 oyun içi çevirilerinde bu metinlerdeki adlar kullanılacak (zorluk adları, tema adları, "Önce seç, sonra fırlat", ipucu, rahat mod) — gizlilik politikası çevirileriyle (stüdyo sitesi, dal `sohbet/arrowtile-gizlilik-8dil`) birlikte gözden geçirilir.

## Özet

| Dil | Başlık | Kısa açıklama | Uzun |
|---|---|---|---|
| tr | Arrowtile: Ok Bulmacası (23/30) | Süre yok, internetsiz: 5.000 zorlu seviye, sonra sonsuz bölüm ve günlük bulmaca! (80/80) | 2188/4000 |
| en | Arrowtile: Arrow Puzzle (23/30) | No timers, no internet: 5,000 tough levels, endless chapters and a daily puzzle! (80/80) | 2398/4000 |
| de | Arrowtile: Pfeil-Rätsel (23/30) | Kein Zeitlimit, ohne Internet: 5.000 knifflige Level, dann endlos, täglich neu! (79/80) | 2667/4000 |
| ar | Arrowtile: لغز الأسهم (21/30) | بلا وقت محدد، بلا إنترنت: 5000 مستوى صعب ثم فصول لا تنتهي ولغز جديد كل يوم! (75/80) | 2025/4000 |
| es | Arrowtile: Puzle de flechas (27/30) | Sin tiempo ni internet: 5000 niveles difíciles, capítulos sin fin y reto diario (79/80) | 2605/4000 |
| pt | Arrowtile: Puzzle de Setas (26/30) | Sem timer nem internet: 5.000 fases difíceis, capítulos sem fim e desafio diário (80/80) | 2570/4000 |
| ru | Arrowtile: Пазл со стрелками (28/30) | Без таймера и интернета: 5000 сложных уровней, бесконечные главы и задача дня (77/80) | 2542/4000 |
| id | Arrowtile: Teka-teki Panah (26/30) | Tanpa timer & internet: 5.000 level sulit, bab tanpa akhir, teka-teki harian! (77/80) | 2534/4000 |

## Play Console notları

- Geliştirici adı: **Demir Games Studio**. Kategori: Oyun › Bulmaca. Hedef kitle 13+.
- "Reklam içerir": Evet. "Uygulama içi satın alma": Evet (`remove_ads`).
- Gizlilik politikası: https://ttuncaydemirr-beep.github.io/privacy/arrowtile/ — Destek: nilkaren.tuncay.demir@gmail.com
- 1.3.0'da eklenecek Play dilleri: es-419 ve es-ES (aynı metin), pt-BR, ru-RU, id. Ekran görüntüleri bu dillerde 1.3.0 oyun çevirisinden sonra üretilir (Sohbet).

## Türkçe (tr-TR)

**Başlık (23/30):** Arrowtile: Ok Bulmacası

**Kısa açıklama (80/80):** Süre yok, internetsiz: 5.000 zorlu seviye, sonra sonsuz bölüm ve günlük bulmaca!

**Uzun açıklama (2188/4000):**

```
Arrowtile sakin ve akıllı bir ok bulmacası. Tahtadaki bir oka dokun; ok baktığı yöne kayar. Yolu açıksa tahtadan kaçar, önünde başka bir ok varsa çarpıp geri döner. Doğru sırayı bul ve tahtayı boşalt!

NEDEN ARROWTILE?
• Süre sınırı yok: Hiçbir seviyede geri sayım yok. İstediğin kadar düşün.
• İnternetsiz oynanır: Uçakta, metroda, yaylada… Bütün bulmacalar cihazında.
• Gerçekten zorlu bulmacalar: 28x45’e varan dev tahtalar, kıvrımlı yılan oklar, yüzlerce ince ok ve her gün yeni bir günlük bulmaca. Her çarpışma bir can götürür; acele etme, düşün.

İÇİNDEKİLER
• 250 bölümde 5.000 seviye, ardından sonsuz devam: her bölümde 20 seviye var; 5 Kolay, 5 Orta, 5 Zor ve 5 Aşırı zor sırayla gelir. Tahta bölümden bölüme büyür; en büyüğe ulaşınca yeni bir tur küçük tahtayla yeniden başlar.
• Dürüst zorluk etiketleri: Kolay, Orta, Zor, Aşırı zor. Her seviyenin kademesi çözücünün ölçtüğü doluluk, başta çıkabilen ok oranı ve derinlikle doğrulanır; Aşırı zor seviyeler daha çok jeton verir.
• Günlük bulmaca: Her gün yeni bir bulmaca, seri sayacı ve kupa takvimi.
• Günlük ödül: 7 günlük seride her gün jeton, son gün ücretsiz ipucu.
• İpucu: Çıkabilecek bir oku parlatır. Jetonla al ya da isteğe bağlı bir reklam izleyerek kazan.
• Rahat mod: Can yok, yalnızca bulmaca.
• “Önce seç, sonra fırlat” seçeneği: İlk dokunuş oku ve yolunu gösterir, ikinci dokunuş fırlatır. Komşu oka yanlışlıkla dokunmak tarih oluyor.
• İki parmakla yakınlaştır, tek parmakla tahtada gez; tek dokunuşla tahtayı ekrana sığdır.
• Renkli ya da tek renk oklar ve beş ok teması: Emaye, Lokum, Çini, Bakır, Gece Lambası.
• Açık, koyu ya da otomatik görünüm; yüksek kontrast seçeneği.
• 8 dil: Türkçe, İngilizce, Almanca, Arapça (sağdan sola tam destek), İspanyolca, Portekizce, Rusça ve Endonezce.
• İlerlemeni bir kodla dışa aktar, yeni cihazında içe aktar.

ADİL OYUN
Seviye aralarındaki reklamlar en erken üç seviyede bir ve en az üç dakika arayla gelir. İlk 12 seviye tamamen reklamsızdır; seviye ortasında asla reklam yoktur. İstersen reklamları tek seferlik bir satın alımla kalıcı olarak kaldırabilirsin. Ödüllü reklamlar her zaman isteğe bağlıdır.

Soruların ve önerilerin için: nilkaren.tuncay.demir@gmail.com
```

## English (en-US)

**Başlık (23/30):** Arrowtile: Arrow Puzzle

**Kısa açıklama (80/80):** No timers, no internet: 5,000 tough levels, endless chapters and a daily puzzle!

**Uzun açıklama (2398/4000):**

```
Arrowtile is a calm, clever arrow puzzle. Tap an arrow and it slides the way it points. If the path is clear it escapes the board; if another arrow is in the way it bumps and slides back. Find the right order and clear the board!

WHY ARROWTILE?
• No timers: There is no countdown in any level. Take all the time you need.
• Play without internet: On a plane, on the subway, in the mountains… every puzzle lives on your device.
• Genuinely tough puzzles: giant boards up to 28×45, bending snake arrows, hundreds of slim arrows and a fresh daily puzzle every day. Every crash costs a life, so take your time and think.

WHAT’S INSIDE
• 5,000 levels in 250 chapters, then it never ends: every chapter has 20 levels, and 5 Easy, 5 Medium, 5 Hard and 5 Very hard levels come in turn. The board grows from chapter to chapter; once it reaches the largest size, a new round starts again with a small board.
• Honest difficulty labels: Easy, Medium, Hard, Very hard. Each level’s tier is verified by our solver from density, the share of arrows free at the start and depth; Very hard levels pay more coins.
• Daily puzzle: a fresh puzzle every day, a streak counter and a trophy calendar.
• Daily reward: in a 7-day streak you get coins every day and a free hint on the last day.
• Hint: highlights an arrow that can escape. Buy it with coins or earn it by watching an optional ad.
• Relaxed mode: no lives, just the puzzle.
• “Select, then launch” option: the first tap shows the arrow and its path, the second tap launches it. No more accidental taps on the neighbouring arrow.
• Pinch with two fingers to zoom, drag with one finger to move around the board; fit the whole board to the screen with one tap.
• Coloured or single-colour arrows and five arrow themes: Enamel, Delight, Tile, Copper and Night Light.
• Light, dark or automatic appearance; a high-contrast option.
• 8 languages: Turkish, English, German, Arabic (full right-to-left support), Spanish, Portuguese, Russian and Indonesian.
• Export your progress as a code and import it on a new device.

FAIR PLAY
Ads between levels appear at most once every three levels and at least three minutes apart. The first 12 levels are completely ad-free, and there are never ads in the middle of a level. If you like, remove ads for good with a one-time purchase. Rewarded ads are always optional.

Questions or ideas? nilkaren.tuncay.demir@gmail.com
```

## Deutsch (de-DE)

**Başlık (23/30):** Arrowtile: Pfeil-Rätsel

**Kısa açıklama (79/80):** Kein Zeitlimit, ohne Internet: 5.000 knifflige Level, dann endlos, täglich neu!

**Uzun açıklama (2667/4000):**

```
Arrowtile ist ein ruhiges, cleveres Pfeil-Rätsel. Tippe auf einen Pfeil, und er gleitet in seine Richtung. Ist der Weg frei, verlässt er das Brett; steht ein anderer Pfeil im Weg, stößt er an und gleitet zurück. Finde die richtige Reihenfolge und räume das Brett leer!

WARUM ARROWTILE?
• Kein Zeitlimit: In keinem Level läuft ein Countdown. Denk so lange nach, wie du willst.
• Ohne Internet spielbar: Im Flugzeug, in der U-Bahn, in den Bergen… alle Rätsel sind auf deinem Gerät.
• Richtig knifflig: riesige Bretter bis 28×45, gebogene Schlangenpfeile, Hunderte schmale Pfeile und jeden Tag ein neues Tagesrätsel. Jeder Zusammenstoß kostet ein Leben – lass dir Zeit und denk nach.

DAS ERWARTET DICH
• 5.000 Level in 250 Kapiteln, danach geht es endlos weiter: Jedes Kapitel hat 20 Level; 5 leichte, 5 mittlere, 5 schwere und 5 sehr schwere Level wechseln sich ab. Das Brett wächst von Kapitel zu Kapitel; hat es die größte Größe erreicht, beginnt eine neue Runde wieder mit einem kleinen Brett.
• Ehrliche Schwierigkeitsangaben: Leicht, Mittel, Schwer, Sehr schwer. Die Stufe jedes Levels prüft unser Löser anhand von Dichte, Anteil der anfangs freien Pfeile und Tiefe; sehr schwere Level bringen mehr Münzen.
• Tagesrätsel: jeden Tag ein neues Rätsel, eine Serienzählung und ein Pokal-Kalender.
• Tagesbelohnung: In einer 7-Tage-Serie gibt es jeden Tag Münzen und am letzten Tag einen kostenlosen Tipp.
• Tipp: lässt einen Pfeil aufleuchten, der herauskann. Kaufe ihn mit Münzen oder verdiene ihn, indem du eine freiwillige Werbung ansiehst.
• Entspannter Modus: keine Leben, nur das Rätsel.
• Die Option „Erst wählen, dann starten“: Der erste Tipp zeigt den Pfeil und seinen Weg, der zweite startet ihn. Kein versehentliches Antippen des Nachbarpfeils mehr.
• Mit zwei Fingern zoomen, mit einem Finger über das Brett wandern; mit einem Tipp das ganze Brett auf den Bildschirm einpassen.
• Bunte oder einfarbige Pfeile und fünf Pfeil-Designs: Emaille, Lokum, Fliese, Kupfer und Nachtlicht.
• Helle, dunkle oder automatische Darstellung; eine Option für hohen Kontrast.
• 8 Sprachen: Türkisch, Englisch, Deutsch, Arabisch (volle Rechts-nach-links-Unterstützung), Spanisch, Portugiesisch, Russisch und Indonesisch.
• Fortschritt als Code exportieren und auf einem neuen Gerät importieren.

FAIR GESPIELT
Werbung zwischen den Levels erscheint höchstens alle drei Level und mit mindestens drei Minuten Abstand. Die ersten 12 Level sind komplett werbefrei, und mitten im Level gibt es nie Werbung. Wenn du möchtest, entfernst du die Werbung dauerhaft mit einem einmaligen Kauf. Belohnungswerbung ist immer freiwillig.

Fragen oder Ideen? nilkaren.tuncay.demir@gmail.com
```

## العربية (ar)

**Başlık (21/30):** Arrowtile: لغز الأسهم

**Kısa açıklama (75/80):** بلا وقت محدد، بلا إنترنت: 5000 مستوى صعب ثم فصول لا تنتهي ولغز جديد كل يوم!

**Uzun açıklama (2025/4000):**

```
Arrowtile لغز أسهم هادئ وذكي. المس سهمًا فينزلق في الاتجاه الذي يشير إليه. إذا كان الطريق مفتوحًا يخرج من اللوحة، وإذا اعترضه سهم آخر يصطدم به ويعود. اعثر على الترتيب الصحيح وأفرغ اللوحة!

لماذا Arrowtile؟
• بلا وقت محدد: لا يوجد عدّ تنازلي في أي مستوى. فكّر كما تشاء.
• تلعب بلا إنترنت: في الطائرة أو المترو أو الجبال… كل الألغاز على جهازك.
• ألغاز صعبة فعلًا: لوحات ضخمة حتى 28×45، وأسهم منحنية كالأفعى، ومئات الأسهم الرفيعة، ولغز يومي جديد كل يوم. كل اصطدام يكلّفك روحًا، فلا تستعجل وفكّر.

ماذا ستجد؟
• 5000 مستوى في 250 فصلًا، ثم تستمر اللعبة بلا نهاية: في كل فصل 20 مستوى، وتتوالى 5 مستويات سهلة و5 متوسطة و5 صعبة و5 صعبة جدًا. تكبر اللوحة من فصل إلى آخر؛ وعندما تبلغ أكبر حجم تبدأ جولة جديدة بلوحة صغيرة من جديد.
• تصنيفات صعوبة صادقة: سهل، متوسط، صعب، صعب جدًا. يتحقق برنامج الحل من مستوى كل مستوى عبر الكثافة ونسبة الأسهم الحرة في البداية والعمق؛ والمستويات الصعبة جدًا تمنح عملات أكثر.
• لغز اليوم: لغز جديد كل يوم، مع عدّاد للسلسلة وتقويم للكؤوس.
• المكافأة اليومية: في سلسلة من 7 أيام تحصل كل يوم على عملات، وفي اليوم الأخير على تلميح مجاني.
• التلميح: يُبرز سهمًا يمكنه الخروج. اشتره بالعملات أو اكسبه بمشاهدة إعلان اختياري.
• الوضع المريح: بلا أرواح، اللغز فقط.
• خيار «اختر أولًا ثم أطلق»: اللمسة الأولى تُظهر السهم ومساره، والثانية تطلقه. لا مزيد من لمس السهم المجاور بالخطأ.
• كبّر بإصبعين وتنقّل في اللوحة بإصبع واحد، وأدخل اللوحة كاملة في الشاشة بلمسة واحدة.
• أسهم ملوّنة أو بلون واحد، وخمسة أشكال للأسهم: مينا، راحة الحلقوم، قيشاني، نحاس، ضوء الليل.
• مظهر فاتح أو داكن أو تلقائي، مع خيار التباين العالي.
• 8 لغات: التركية والإنجليزية والألمانية والعربية (دعم كامل للكتابة من اليمين إلى اليسار) والإسبانية والبرتغالية والروسية والإندونيسية.
• صدّر تقدّمك برمز واستورده على جهاز جديد.

لعب عادل
تظهر الإعلانات بين المستويات مرة كل ثلاثة مستويات على الأكثر، وبفاصل ثلاث دقائق على الأقل. أول 12 مستوى خالية تمامًا من الإعلانات، ولا تظهر الإعلانات أبدًا في منتصف المستوى. يمكنك إزالة الإعلانات نهائيًا بشراء لمرة واحدة. الإعلانات بمكافأة اختيارية دائمًا.

لديك سؤال أو اقتراح؟ nilkaren.tuncay.demir@gmail.com
```

## Español (es-419 + es-ES)

**Başlık (27/30):** Arrowtile: Puzle de flechas

**Kısa açıklama (79/80):** Sin tiempo ni internet: 5000 niveles difíciles, capítulos sin fin y reto diario

**Uzun açıklama (2605/4000):**

```
Arrowtile es un puzle de flechas tranquilo e ingenioso. Toca una flecha del tablero y se desliza hacia donde apunta. Si el camino está libre, sale del tablero; si hay otra flecha delante, choca y vuelve atrás. ¡Encuentra el orden correcto y vacía el tablero!

¿POR QUÉ ARROWTILE?
• Sin límite de tiempo: ningún nivel tiene cuenta atrás. Piensa todo lo que quieras.
• Se juega sin internet: en el avión, en el metro, en la montaña… Todos los puzles están en tu dispositivo.
• Puzles realmente difíciles: tableros gigantes de hasta 28x45, flechas serpiente con curvas, cientos de flechas finas y un puzle diario nuevo cada día. Cada choque te cuesta una vida; no tengas prisa, piensa.

QUÉ INCLUYE
• 5000 niveles en 250 capítulos y luego sigue sin fin: cada capítulo tiene 20 niveles; llegan en orden 5 Fáciles, 5 Medios, 5 Difíciles y 5 Extremos. El tablero crece de un capítulo a otro; al llegar al más grande, empieza una nueva vuelta con un tablero pequeño.
• Etiquetas de dificultad honestas: Fácil, Medio, Difícil, Extremo. El nivel de cada reto se verifica con la ocupación que mide el solucionador, la proporción de flechas que pueden salir al inicio y la profundidad; los niveles Extremos dan más monedas.
• Puzle diario: un puzle nuevo cada día, contador de racha y calendario de trofeos.
• Recompensa diaria: en una racha de 7 días, monedas cada día y una pista gratis el último día.
• Pista: ilumina una flecha que puede salir. Consíguela con monedas o ganándola al ver un anuncio opcional.
• Modo relajado: sin vidas, solo el puzle.
• Opción «Primero elige, luego lanza»: el primer toque muestra la flecha y su camino, el segundo la lanza. Tocar sin querer la flecha de al lado es cosa del pasado.
• Zoom con dos dedos y desplazamiento por el tablero con uno; con un toque, el tablero se ajusta a la pantalla.
• Flechas de colores o de un solo color y cinco temas de flechas: Esmalte, Delicia, Azulejo, Cobre, Luz nocturna.
• Aspecto claro, oscuro o automático; opción de alto contraste.
• 8 idiomas: turco, inglés, alemán, árabe (con compatibilidad total de derecha a izquierda), español, portugués, ruso e indonesio.
• Exporta tu progreso con un código e impórtalo en tu nuevo dispositivo.

JUEGO LIMPIO
Los anuncios entre niveles aparecen como mínimo cada tres niveles y con al menos tres minutos de diferencia. Los primeros 12 niveles no tienen ningún anuncio; nunca hay anuncios en mitad de un nivel. Si quieres, puedes quitar los anuncios para siempre con una compra única. Los anuncios con recompensa siempre son opcionales.

Para preguntas y sugerencias: nilkaren.tuncay.demir@gmail.com
```

## Português (pt-BR)

**Başlık (26/30):** Arrowtile: Puzzle de Setas

**Kısa açıklama (80/80):** Sem timer nem internet: 5.000 fases difíceis, capítulos sem fim e desafio diário

**Uzun açıklama (2570/4000):**

```
Arrowtile é um quebra-cabeça de setas calmo e inteligente. Toque em uma seta do tabuleiro e ela desliza para onde aponta. Se o caminho estiver livre, ela sai do tabuleiro; se houver outra seta na frente, ela bate e volta. Descubra a ordem certa e esvazie o tabuleiro!

POR QUE ARROWTILE?
• Sem limite de tempo: nenhuma fase tem contagem regressiva. Pense o quanto quiser.
• Joga-se sem internet: no avião, no metrô, no sítio… Todos os quebra-cabeças ficam no seu dispositivo.
• Quebra-cabeças realmente difíceis: tabuleiros gigantes de até 28x45, setas-cobra cheias de curvas, centenas de setas finas e um desafio diário novo todo dia. Cada batida custa uma vida; não tenha pressa, pense.

O QUE VEM NO JOGO
• 5.000 fases em 250 capítulos e depois segue sem fim: cada capítulo tem 20 fases; vêm em sequência 5 Fáceis, 5 Médias, 5 Difíceis e 5 Extremas. O tabuleiro cresce de capítulo em capítulo; ao chegar ao maior, começa uma nova volta com um tabuleiro pequeno.
• Rótulos de dificuldade honestos: Fácil, Média, Difícil, Extrema. O nível de cada fase é verificado pela ocupação medida pelo solucionador, pela proporção de setas que podem sair no início e pela profundidade; as fases Extremas dão mais moedas.
• Desafio diário: um quebra-cabeça novo todo dia, contador de sequência e calendário de troféus.
• Recompensa diária: em uma sequência de 7 dias, moedas todo dia e uma dica grátis no último dia.
• Dica: destaca uma seta que pode sair. Ganhe com moedas ou assistindo a um anúncio opcional.
• Modo relaxado: sem vidas, só o quebra-cabeça.
• Opção “Primeiro escolha, depois lance”: o primeiro toque mostra a seta e seu caminho, o segundo a lança. Tocar sem querer na seta vizinha virou coisa do passado.
• Zoom com dois dedos e navegação pelo tabuleiro com um; com um toque, o tabuleiro se ajusta à tela.
• Setas coloridas ou de uma cor só e cinco temas de setas: Esmalte, Delícia, Azulejo, Cobre, Luz de Cabeceira.
• Aparência clara, escura ou automática; opção de alto contraste.
• 8 idiomas: turco, inglês, alemão, árabe (com suporte total da direita para a esquerda), espanhol, português, russo e indonésio.
• Exporte seu progresso com um código e importe no seu novo dispositivo.

JOGO LIMPO
Os anúncios entre as fases aparecem no mínimo a cada três fases e com pelo menos três minutos de intervalo. As primeiras 12 fases não têm nenhum anúncio; nunca há anúncios no meio de uma fase. Se quiser, você pode remover os anúncios para sempre com uma compra única. Os anúncios premiados são sempre opcionais.

Dúvidas e sugestões: nilkaren.tuncay.demir@gmail.com
```

## Русский (ru-RU)

**Başlık (28/30):** Arrowtile: Пазл со стрелками

**Kısa açıklama (77/80):** Без таймера и интернета: 5000 сложных уровней, бесконечные главы и задача дня

**Uzun açıklama (2542/4000):**

```
Arrowtile — спокойная и хитрая головоломка со стрелками. Коснись стрелки на поле, и она поедет туда, куда смотрит. Если путь свободен, она покинет поле; если впереди другая стрелка, она ударится и вернётся. Найди правильный порядок и очисти поле!

ПОЧЕМУ ARROWTILE?
• Без ограничения по времени: ни на одном уровне нет обратного отсчёта. Думай сколько хочешь.
• Играй без интернета: в самолёте, в метро, на даче… Все головоломки — на твоём устройстве.
• Действительно сложные головоломки: огромные поля до 28x45, изогнутые стрелки-змейки, сотни тонких стрелок и новая ежедневная головоломка каждый день. Каждое столкновение отнимает жизнь; не спеши, думай.

ЧТО ВНУТРИ
• 5000 уровней в 250 главах, а дальше — бесконечно: в каждой главе по 20 уровней; по порядку идут 5 лёгких, 5 средних, 5 сложных и 5 очень сложных. Поле растёт от главы к главе; дойдя до самого большого, начинается новый круг с маленького поля.
• Честные метки сложности: Лёгкий, Средний, Сложный, Очень сложный. Ступень каждого уровня подтверждается заполненностью, которую измеряет решатель, долей стрелок, способных выйти в начале, и глубиной; очень сложные уровни дают больше монет.
• Ежедневная головоломка: новая головоломка каждый день, счётчик серии и календарь трофеев.
• Ежедневная награда: в серии из 7 дней — монеты каждый день и бесплатная подсказка в последний день.
• Подсказка: подсвечивает стрелку, которая может выйти. Получай за монеты или за просмотр необязательной рекламы.
• Спокойный режим: без жизней, только головоломка.
• Опция «Сначала выбери, потом запусти»: первое касание показывает стрелку и её путь, второе запускает её. Случайно задеть соседнюю стрелку — больше не проблема.
• Масштабируй двумя пальцами, перемещайся по полю одним; одним касанием поле помещается на экран.
• Цветные или одноцветные стрелки и пять тем стрелок: Эмаль, Рахат-лукум, Изразец, Медь, Ночник.
• Светлое, тёмное или автоматическое оформление; режим высокой контрастности.
• 8 языков: турецкий, английский, немецкий, арабский (с полной поддержкой письма справа налево), испанский, португальский, русский и индонезийский.
• Экспортируй свой прогресс в виде кода и импортируй его на новом устройстве.

ЧЕСТНАЯ ИГРА
Реклама между уровнями появляется не чаще чем раз в три уровня и с интервалом не менее трёх минут. Первые 12 уровней полностью без рекламы; в середине уровня рекламы не бывает никогда. Если хочешь, можно навсегда отключить рекламу разовой покупкой. Реклама с вознаграждением всегда необязательна.

Вопросы и предложения: nilkaren.tuncay.demir@gmail.com
```

## Bahasa Indonesia (id)

**Başlık (26/30):** Arrowtile: Teka-teki Panah

**Kısa açıklama (77/80):** Tanpa timer & internet: 5.000 level sulit, bab tanpa akhir, teka-teki harian!

**Uzun açıklama (2534/4000):**

```
Arrowtile adalah teka-teki panah yang tenang dan cerdas. Ketuk sebuah panah di papan, dan panah itu meluncur ke arah yang ditunjuknya. Jika jalurnya kosong, panah keluar dari papan; jika ada panah lain di depannya, panah itu menabrak lalu kembali. Temukan urutan yang tepat dan kosongkan papan!

KENAPA ARROWTILE?
• Tanpa batas waktu: tidak ada hitung mundur di level mana pun. Berpikirlah sepuasmu.
• Bisa dimainkan tanpa internet: di pesawat, di kereta bawah tanah, di pegunungan… Semua teka-teki ada di perangkatmu.
• Teka-teki yang benar-benar sulit: papan raksasa hingga 28x45, panah ular yang berkelok, ratusan panah ramping, dan teka-teki harian baru setiap hari. Setiap tabrakan mengurangi satu nyawa; jangan terburu-buru, berpikirlah.

ISI GAME
• 5.000 level dalam 250 bab, lalu berlanjut tanpa akhir: setiap bab berisi 20 level; urutannya 5 Mudah, 5 Sedang, 5 Sulit, dan 5 Sangat sulit. Papan membesar dari bab ke bab; setelah mencapai yang terbesar, putaran baru dimulai lagi dengan papan kecil.
• Label kesulitan yang jujur: Mudah, Sedang, Sulit, Sangat sulit. Tingkat setiap level diverifikasi dari kepadatan yang diukur oleh solver, rasio panah yang bisa keluar di awal, dan kedalaman; level Sangat sulit memberi lebih banyak koin.
• Teka-teki harian: teka-teki baru setiap hari, penghitung rentetan, dan kalender trofi.
• Hadiah harian: pada rentetan 7 hari, koin setiap hari dan petunjuk gratis di hari terakhir.
• Petunjuk: menyorot panah yang bisa keluar. Beli dengan koin atau dapatkan dengan menonton iklan opsional.
• Mode santai: tanpa nyawa, hanya teka-teki.
• Opsi “Pilih dulu, baru luncurkan”: ketukan pertama menunjukkan panah dan jalurnya, ketukan kedua meluncurkannya. Salah ketuk panah di sebelahnya tinggal kenangan.
• Perbesar dengan dua jari, geser papan dengan satu jari; satu ketukan memuat seluruh papan di layar.
• Panah berwarna atau satu warna dan lima tema panah: Enamel, Lokum, Ubin, Tembaga, Lampu Malam.
• Tampilan terang, gelap, atau otomatis; opsi kontras tinggi.
• 8 bahasa: Turki, Inggris, Jerman, Arab (dukungan penuh kanan-ke-kiri), Spanyol, Portugis, Rusia, dan Indonesia.
• Ekspor kemajuanmu sebagai kode, lalu impor di perangkat barumu.

BERMAIN ADIL
Iklan di antara level muncul paling cepat setiap tiga level dan berjarak minimal tiga menit. 12 level pertama sepenuhnya bebas iklan; tidak pernah ada iklan di tengah level. Jika mau, kamu bisa menghapus iklan selamanya dengan sekali pembelian. Iklan berhadiah selalu opsional.

Pertanyaan dan saran: nilkaren.tuncay.demir@gmail.com
```
