"""What people type into the library's search field, by movement and by part of the body.

Exercise names stay English on every page, so a reader who types Kniebeugen, sentadilla or 深蹲 would find
only the lifts with a guide of their own. These words are never shown: build_site.py adds them to a row's
data-search. A word goes to a lift when the pattern fits its English name (and its section, where one is given).
"""
import functools
import re

CHEST, SHOULDERS, ARMS = ('chest',), ('shoulders',), ('biceps', 'triceps', 'forearms')
CORE, LEGS = ('abs', 'obliques'), ('quads', 'glutes', 'hamstrings', 'calves')

PARTS = [
    (('chest',), dict(en='pecs', de='Brustmuskeln', fr='pecs poitrine', it='pettorali', id='otot dada', es='pectorales', pt='peito peitoral',
                      vi='ngực', ja='胸 大胸筋', ko='가슴 흉근', zh='胸 胸肌')),
    (('back',), dict(en='lats', de='Rückenmuskeln', fr='dos dorsaux', it='dorsali', id='otot punggung sayap', es='espalda dorsales', pt='costas dorsais',
                     vi='lưng xô', ja='背中 広背筋', ko='등 광배근', zh='背 背肌')),
    (('shoulders',), dict(en='delts shoulders', de='Schultern', fr='épaules deltoïdes', it='spalle deltoidi', id='otot bahu', es='hombros deltoides',
                          pt='ombros deltoides', vi='vai', ja='肩 三角筋', ko='어깨 삼각근', zh='肩 肩膀 三角肌')),
    (ARMS, dict(en='arms', de='Arme', fr='bras', it='braccia', id='lengan tangan', es='brazos', pt='braços', vi='tay', ja='腕', ko='팔', zh='手臂')),
    (CORE, dict(en='core abs stomach abdominals', de='Bauch Bauchmuskeln Rumpf Core', fr='ventre abdominaux', it='pancia addominali core', id='perut core',
                es='abdomen abdominales core', pt='barriga abdômen core', vi='bụng cơ bụng', ja='腹筋 お腹 体幹', ko='복근 배 코어', zh='腹肌 核心 肚子')),
    (LEGS, dict(en='legs', de='Beine', fr='jambes', it='gambe', id='kaki', es='piernas', pt='pernas', vi='chân', ja='脚 足 下半身', ko='하체 다리', zh='腿 腿部 下肢')),
    (('quads',), dict(en='thighs', de='Oberschenkel', fr='cuisses', it='cosce', id='paha', es='muslos cuádriceps', pt='coxas', vi='đùi', ja='太もも', ko='허벅지', zh='大腿')),
    (('hamstrings',), dict(en='thighs', de='Oberschenkel', fr='cuisses', it='cosce', id='paha', es='muslos', pt='coxas', vi='đùi', ja='太もも', ko='허벅지', zh='大腿')),
    (('glutes',), dict(en='butt booty', de='Po Gesäß Hüfte', fr='fesses hanches', it='sedere anche', id='pantat pinggul', es='glúteos cola cadera', pt='bumbum quadril',
                       vi='mông hông', ja='お尻 股関節', ko='엉덩이 둔근', zh='臀 屁股 髖')),
    (('calves',), dict(en='calf', de='Wade Waden', fr='mollets', it='polpacci', id='betis', es='pantorrillas gemelos', pt='panturrilhas', vi='bắp chân bắp chuối',
                       ja='ふくらはぎ', ko='종아리', zh='小腿')),
    (('forearms',), dict(en='grip wrist', de='Unterarme Griffkraft Handgelenk', fr='poigne poignet', it='presa polso', id='genggaman pergelangan', es='agarre muñeca',
                         pt='pegada punho', vi='cẳng tay cổ tay', ja='握力 手首', ko='악력 손목', zh='握力 手腕')),
]

MOVES = [
    # legs
    (r'Squat', None, dict(en='squats', de='Kniebeuge Kniebeugen', fr='squats accroupissement', it='accosciata', id='jongkok', es='sentadilla sentadillas',
                          pt='agachamento agachamentos', vi='gánh đùi ngồi xổm', ja='スクワット', ko='스쿼트', zh='深蹲')),
    (r'Lunge|Split Squat', None, dict(en='lunges', de='Ausfallschritt Ausfallschritte', fr='fente fentes', it='affondo affondi', id='lunges',
                                      es='zancada zancadas estocada estocadas desplante', pt='afundo afundos avanço', vi='chùng chân bước dài', ja='ランジ',
                                      ko='런지', zh='弓步蹲 弓箭步 分腿蹲')),
    (r'Bulgarian|Rear-Foot', None, dict(de='bulgarische', fr='bulgare', it='bulgaro bulgari', id='bulgarian', es='búlgara búlgaras', pt='búlgaro', vi='bulgaria', ja='ブルガリアン',
                                        ko='불가리안', zh='保加利亞')),
    (r'Deadlift|Rack Pull|Block Pull', None, dict(en='dead lift deadlifts', de='Kreuzheben', fr='soulevé de terre', it='stacco stacchi da terra', id='angkat beban',
                                                  es='peso muerto', pt='levantamento terra', vi='kéo tạ đất', ja='デッドリフト', ko='데드리프트', zh='硬舉')),
    (r'Romanian Deadlift', None, dict(en='rdl', de='rumänisches rdl', fr='roumain rdl', it='rumeno rdl', id='rdl', es='rumano rdl', pt='romeno rdl stiff', vi='rdl',
                                      ja='ルーマニアンデッドリフト', ko='루마니안', zh='羅馬尼亞')),
    (r'Leg Press', None, dict(de='Beinpresse', fr='presse à cuisses', it='pressa', id='leg press', es='prensa de piernas', pt='prensa', vi='đạp đùi', ja='レッグプレス',
                              ko='레그프레스 레그 프레스', zh='腿推 腿舉')),
    (r'Leg Extension|Single-Leg Extension', None, dict(de='Beinstrecker Beinstrecken', fr='extension de jambes', it='estensione gambe', id='leg extension',
                                                       es='extensión de piernas cuádriceps', pt='cadeira extensora', vi='đá đùi trước', ja='レッグエクステンション',
                                                       ko='레그익스텐션 레그 익스텐션', zh='腿伸展 腿屈伸')),
    (r'Leg Curl|Single-Leg Curl|Nordic|Sliding Curl|Glute-Ham', None, dict(de='Beinbeuger Beincurl', fr='leg curl flexion de jambes', it='curl femorale', id='leg curl',
                                                                          es='curl femoral femorales', pt='mesa flexora cadeira flexora', vi='móc đùi sau cuốn đùi',
                                                                          ja='レッグカール', ko='레그컬 레그 컬', zh='腿彎舉 腿後勾')),
    (r'Step-Up', None, dict(en='step ups', de='Aufsteiger Aufsteigen', fr='montée sur banc', it='salita su panca', id='naik bangku', es='subida al cajón', pt='subida no banco',
                            vi='bước lên bục', ja='ステップアップ 踏み台昇降', ko='스텝업', zh='登階')),
    (r'Jump|Burpee|Plyometric', None, dict(en='plyo jumping', de='Sprung Springen Sprünge', fr='saut sauts', it='salto salti', id='lompat', es='salto saltos', pt='salto pulo',
                                           vi='nhảy bật', ja='ジャンプ', ko='점프', zh='跳 跳躍')),
    (r'Jump Rope', None, dict(en='skipping rope', de='Seilspringen', fr='corde à sauter', it='salto della corda', id='skipping lompat tali', es='saltar la cuerda comba',
                              pt='pular corda', vi='nhảy dây', ja='縄跳び', ko='줄넘기', zh='跳繩')),
    (r'Hip Thrust|Glute Bridge|Frog Pump|Hip Lift', None, dict(en='hip thrusts bridges', de='Beckenheben Hüftheben Brücke', fr='relevé de bassin pont fessier', it='ponte glutei',
                                                               id='angkat pinggul', es='empuje de cadera puente de glúteos', pt='elevação pélvica ponte', vi='nâng hông đẩy hông',
                                                               ja='ヒップスラスト ヒップリフト', ko='힙쓰러스트 힙 쓰러스트 브릿지', zh='臀推 臀橋')),
    (r'Hip Abduction|Clamshell', None, dict(de='Abduktoren Abduktion abspreizen', fr='abduction abducteurs', it='abduttori abduzione', id='abduksi', es='abducción abductores',
                                            pt='abdução cadeira abdutora', vi='dạng hông mở hông', ja='アブダクション 外転', ko='어브덕션 아웃타이', zh='髖外展')),
    (r'Hip Adduction|Copenhagen', None, dict(de='Adduktoren Adduktion', fr='adduction adducteurs', it='adduttori adduzione', id='aduksi', es='aducción aductores',
                                             pt='adução cadeira adutora', vi='khép đùi khép hông', ja='アダクション 内転', ko='어덕션 이너타이', zh='髖內收')),
    (r'Kickback', None, dict(en='kick back', de='Kickbacks', fr='extension de hanche', it='slanci', id='kickback', es='patada de glúteo', pt='coice', vi='đá chân sau đá mông',
                             ja='キックバック', ko='킥백', zh='後踢 後踢腿')),
    (r'Calf|Plantar', None, dict(en='calves calf raises heel', de='Wadenheben', fr='élévation mollets extension mollets', it='sollevamento polpacci', id='angkat tumit',
                                 es='elevación de talones gemelos', pt='elevação de panturrilha', vi='nhón chân nhón gót', ja='カーフレイズ', ko='카프레이즈 카프 레이즈', zh='提踵 舉踵')),
    (r'Tibialis|Dorsiflexion', None, dict(en='shin', de='Schienbein', fr='tibia', it='tibia', id='tulang kering', es='tibial espinilla', pt='tibial canela', vi='ống chân cẳng chân trước',
                                          ja='すね 前脛骨筋', ko='정강이 전경골근', zh='脛骨前肌')),
    (r'Dumbbell', None, dict(en='dumbell dumbells db')),  # the usual misspelling
    (r'Kettlebell', None, dict(en='kettle bell', de='Kugelhantel', fr='kettlebell girya', it='ghirya', id='kettlebell', es='pesa rusa', pt='kettlebell', vi='tạ ấm tạ chuông',
                               ja='ケトルベル', ko='케틀벨', zh='壺鈴')),
    (r'Good Morning', None, dict(de='Rumpfbeugen', fr='good morning', it='buongiorno', es='buenos días', pt='bom dia', vi='gập lưng', ja='グッドモーニング', ko='굿모닝', zh='早安')),
    (r'Clean|Snatch|Jerk|Thruster', None, dict(en='olympic weightlifting', de='Umsetzen Reißen Stoßen Gewichtheben', fr='épaulé arraché jeté haltérophilie',
                                               it='girata strappo slancio pesistica', id='angkat besi', es='cargada arrancada envión halterofilia', pt='arremesso arranco levantamento olímpico',
                                               vi='cử tạ cử giật cử đẩy', ja='クリーン スナッチ ジャーク 重量挙げ', ko='클린 스내치 저크 역도', zh='上搏 抓舉 挺舉 舉重')),
    # chest
    (r'Push-Up', None, dict(en='pushups push ups press-up', de='Liegestütz Liegestütze', fr='pompe pompes', it='piegamenti flessioni', id='push up', es='flexión flexiones lagartija lagartijas',
                            pt='flexão flexões', vi='chống đẩy hít đất', ja='腕立て伏せ プッシュアップ', ko='푸시업 푸쉬업 팔굽혀펴기', zh='伏地挺身 俯臥撐')),
    (r'Press', CHEST, dict(de='Bankdrücken Brustpresse Brustdrücken', fr='développé couché', it='panca distensioni', id='bench press', es='press de banca press de pecho', pt='supino',
                           vi='đẩy ngực', ja='ベンチプレス チェストプレス プレス', ko='벤치프레스 벤치 프레스 체스트 프레스', zh='臥推 胸推')),
    (r'Incline', CHEST, dict(en='upper', de='Schrägbank Schrägbankdrücken schräg', fr='développé incliné', it='inclinata', id='dada atas miring', es='inclinado', pt='inclinado', vi='dốc lên ngực trên',
                             ja='インクライン', ko='인클라인 윗가슴', zh='上斜 上胸')),
    (r'Decline', CHEST, dict(en='lower', de='negativ Negativbank', fr='décliné', it='declinata', id='dada bawah', es='declinado', pt='declinado', vi='dốc xuống ngực dưới', ja='デクライン',
                             ko='디클라인 아랫가슴', zh='下斜 下胸')),
    (r'Fly|Crossover|Pec Deck', None, dict(en='flys flyes flies', de='Fliegende Butterfly Flys', fr='écarté écartés papillon', it='croci', id='fly', es='apertura aperturas cruce de poleas',
                                           pt='crucifixo voador peck deck', vi='ép ngực bay ngực', ja='フライ ペックデック', ko='플라이 펙덱', zh='飛鳥 夾胸 蝴蝶機')),
    (r'Dip\b', None, dict(en='dips', de='Dips Barrenstütz', fr='dips', it='parallele', id='dips', es='fondos', pt='mergulho paralelas', vi='xà kép nhúng xà', ja='ディップス', ko='딥스',
                          zh='雙槓 撐體 臂屈伸')),
    (r'Pullover', None, dict(de='Überzüge', fr='pull-over', it='pull over', es='pullover', pt='pullover', vi='kéo tạ qua đầu', ja='プルオーバー', ko='풀오버', zh='仰臥拉舉')),
    # back
    (r'\bRow\b|Rowing', None, dict(en='rows', de='Rudern', fr='rowing tirage', it='rematore', id='rowing dayung', es='remo', pt='remada', vi='chèo kéo lưng', ja='ロウ ローイング', ko='로우 로잉',
                                   zh='划船')),
    (r'Pulldown', None, dict(en='pull down pulldowns', de='Latzug Latziehen', fr='tirage vertical', it='lat machine', id='tarik kabel', es='jalón jalones al pecho', pt='puxada pulley', vi='kéo xô kéo cáp',
                             ja='ラットプルダウン プルダウン', ko='랫풀다운 풀다운', zh='下拉 滑輪下拉')),
    (r'Pull-Up|Chin-Up', None, dict(en='pullups pull ups chinups chin ups', de='Klimmzug Klimmzüge', fr='traction tractions', it='trazione trazioni', id='pull up', es='dominada dominadas',
                                    pt='barra fixa', vi='hít xà kéo xà xà đơn', ja='懸垂 プルアップ チンニング', ko='풀업 턱걸이 친업', zh='引體向上')),
    (r'Shrug', None, dict(en='shrugs traps', de='Schulterheben Nacken', fr='haussement épaules trapèzes', it='scrollate trapezio', id='trapezius', es='encogimiento encogimientos trapecio',
                          pt='encolhimento trapézio', vi='nhún vai cầu vai', ja='シュラッグ 僧帽筋', ko='슈러그 승모근', zh='聳肩 斜方肌')),
    (r'Back Extension|Hip Extension|Hyperextension', None, dict(en='lower back hyperextensions', de='Rückenstrecker Hyperextensions unterer Rücken', fr='extension lombaire lombaires',
                                                                it='iperestensioni lombari', id='punggung bawah', es='extensión lumbar hiperextensiones', pt='extensão lombar hiperextensão',
                                                                vi='ưỡn lưng lưng dưới', ja='バックエクステンション 背筋 腰', ko='백익스텐션 허리', zh='背部伸展 山羊挺身 下背')),
    # shoulders
    (r'Press|Jerk', SHOULDERS, dict(en='military press ohp overhead', de='Schulterdrücken Überkopfdrücken Schulterpresse', fr='développé militaire développé épaules', it='lento avanti military press',
                                    id='shoulder press', es='press militar press de hombros', pt='desenvolvimento', vi='đẩy vai', ja='ショルダープレス プレス', ko='숄더프레스 숄더 프레스 밀리터리 프레스',
                                    zh='肩推')),
    (r'Lateral Raise|Leaning|Lu Raise|Powell', None, dict(en='side raise side lateral raises', de='Seitheben', fr='élévation latérale élévations latérales', it='alzata laterale alzate laterali', id='bahu samping',
                                                          es='elevación lateral elevaciones laterales', pt='elevação lateral', vi='bay vai dang vai nâng ngang', ja='サイドレイズ', ko='사이드 레터럴 레이즈 사레레',
                                                          zh='側平舉')),
    (r'Front Raise', None, dict(en='front raises', de='Frontheben', fr='élévation frontale', it='alzata frontale alzate frontali', id='bahu depan', es='elevación frontal', pt='elevação frontal',
                                vi='nâng tạ trước', ja='フロントレイズ', ko='프론트 레이즈', zh='前平舉')),
    (r'Rear Delt|Reverse Dumbbell Fly|Reverse Pec Deck|Y-Raise|Face Pull', None, dict(en='rear delts', de='hintere Schulter Reverse Butterfly', fr='oiseau arrière épaule', it='deltoidi posteriori alzate posteriori',
                                                                                     id='bahu belakang', es='pájaros deltoides posterior', pt='crucifixo inverso posterior de ombro', vi='vai sau',
                                                                                     ja='リアレイズ リアデルト', ko='후면 리어델트', zh='後三角 反向飛鳥')),
    (r'Upright Row', None, dict(de='aufrechtes Rudern', fr='rowing menton', it='tirate al mento', es='remo al mentón', pt='remada alta', vi='kéo tạ đứng', ja='アップライトロウ', ko='업라이트 로우',
                                zh='直立划船')),
    (r'Internal Rotation|External Rotation', None, dict(en='rotator cuff', de='Rotatorenmanschette', fr='coiffe des rotateurs', it='cuffia dei rotatori', id='rotator cuff', es='manguito rotador',
                                                        pt='manguito rotador', vi='chóp xoay', ja='ローテーターカフ 回旋筋腱板', ko='회전근개', zh='旋轉肌袖')),
    # arms
    (r'Curl', ('biceps',), dict(en='curls', de='Bizeps Bizepscurl Bizepscurls Curls', fr='curls flexion', it='bicipiti', id='bisep', es='bíceps', pt='rosca bíceps', vi='cuốn tay trước', ja='アームカール カール 二頭筋',
                                ko='컬 이두 이두근', zh='彎舉 二頭')),
    (r'Hammer Curl', None, dict(de='Hammercurl Hammercurls', fr='marteau', it='martello', id='hammer', es='martillo', pt='martelo', vi='búa', ja='ハンマーカール', ko='해머컬 해머', zh='錘式')),
    (r'Triceps|Pushdown|Skull Crusher|Close-Grip Bench|Dip', ('triceps',), dict(en='tricep', de='Trizeps Trizepsdrücken Trizepsstrecken Stirndrücken French Press', fr='extension triceps barre au front', it='tricipiti french press', id='trisep',
                                                                              es='tríceps rompecráneos', pt='tríceps testa', vi='tay sau', ja='三頭筋 トライセプス', ko='삼두 삼두근 푸시다운',
                                                                              zh='三頭 三頭肌 下壓')),
    (r'Wrist Curl|Finger Curl', None, dict(de='Handgelenkcurls Unterarmcurls', fr='flexion des poignets', it='curl dei polsi', id='curl pergelangan', es='curl de muñeca', pt='rosca punho', vi='cuốn cổ tay',
                                           ja='リストカール', ko='리스트컬 리스트 컬', zh='腕彎舉')),
    # core
    (r'Crunch|Sit-Up|V-Up', None, dict(en='situps sit ups crunches', de='Crunches Sit-ups Bauchpresse', fr='relevé de buste crunchs', it='crunch', id='sit up', es='encogimiento abdominal', pt='abdominal',
                                       vi='gập bụng', ja='クランチ シットアップ 上体起こし', ko='크런치 싯업 윗몸일으키기', zh='捲腹 仰臥起坐')),
    (r'Plank|Body Saw', None, dict(en='planks', de='Unterarmstütz Planks', fr='planche gainage', it='plank', id='plank', es='plancha', pt='prancha', vi='plank', ja='プランク', ko='플랭크', zh='棒式 平板支撐')),
    (r'Leg Raise|Knee Raise|Toe-to-Bar|Flutter|Scissor', None, dict(en='leg raises knee raises', de='Beinheben Knieheben', fr='relevé de jambes relevé de genoux', it='sollevamento gambe', id='angkat kaki',
                                                                    es='elevación de piernas elevación de rodillas', pt='elevação de pernas', vi='nâng chân nâng gối', ja='レッグレイズ', ko='레그레이즈 레그 레이즈',
                                                                    zh='抬腿 舉腿')),
    (r'Twist|Rotation|Wood Chop|Landmine 180|Windmill', CORE, dict(en='twists', de='Rumpfdrehen Drehung', fr='rotation du buste', it='rotazione busto', id='putar badan', es='giro ruso rotación', pt='rotação de tronco',
                                                                  vi='xoay người', ja='ロシアンツイスト 回旋', ko='러시안 트위스트 회전', zh='轉體 俄羅斯轉體')),
    (r'Side Bend', None, dict(de='Seitbeugen', fr='flexion latérale', it='flessioni laterali', es='flexión lateral', pt='flexão lateral', vi='nghiêng lườn', ja='サイドベント', ko='사이드 벤드', zh='側屈')),
    (r'Carry|Farmer', None, dict(en='farmers walk', de='Farmers Walk tragen', fr='marche du fermier', it='farmer walk camminata', id='farmers walk', es='paseo del granjero', pt='caminhada do fazendeiro',
                                 vi='xách tạ đi bộ', ja='ファーマーズウォーク', ko='파머스 워크 파머스워크', zh='農夫走路')),
]


def words(name, section, lang):
    """Search words for a lift in a language, without those its name already has."""
    out = []
    for sections, w in PARTS:
        if section in sections:
            out += w.get(lang, '').split()
    for pattern, sections, w in _moves():
        if (sections is None or section in sections) and pattern.search(name):
            out += w.get(lang, '').split()
    low = name.lower().split()
    return ' '.join(dict.fromkeys(x for x in out if x.lower() not in low))


@functools.lru_cache(None)
def _moves():
    return [(re.compile(p), s, w) for p, s, w in MOVES]
