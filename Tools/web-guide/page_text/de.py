"""German for page_text/en.py, and the other new sentences of the pages (UI). Exercise names stay English."""

# Lines of the app that read better with words of their own.
NAMES = {'Lunge': 'Ausfallschritt',
         'Squat': 'Kniebeuge',
         'Pull toward you': 'Zum Körper ziehen',
         'Return slowly': 'Langsam zurückführen',
         'Hips and shoulders turn together': 'Becken und Schultern drehen sich gemeinsam',
         'This pinches your shoulders': 'Dabei klemmt es im Schultergelenk',
         'In a front press this pinches your shoulders': 'Vor dem Kopf gedrückt, klemmt es im Schultergelenk',
         'Upright like a post': 'Kerzengerade',
         'Heels up, back straight': 'Fersen erhöht, Rücken gerade',
         'Blades turn up, so nothing gets pinched': 'Schulterblätter drehen sich mit hoch, nichts klemmt',
         'Shift forward, then pull the back foot up': 'Gewicht nach vorn verlagern, dann den hinteren Fuß hochziehen',
         'Reach up at the top': 'Am Ende ganz nach oben strecken'}

LESSONS = {
    'squat': dict(
        title='Kniebeugen richtig machen: Technik in Röntgenansicht | MUSQ',
        h1='Kniebeugen richtig machen',
        desc='Kniebeuge in Röntgenansicht: ganzer Fuß am Boden, Knie Richtung Zehen, Po zurück wie auf einen Stuhl. Sieh, was Knie in X-Stellung und ein runder Rücken anrichten.',
        intro='Jedes Mal, wenn du dich hinsetzt und wieder aufstehst, machst du eine Kniebeuge. Der Film zeigt diese Bewegung an Knochen und Muskeln: Vordere Oberschenkel und Po heben dich hoch, während der Rücken gerade wie ein Stock bleibt.',
        steps=['Stell dich vor einen Stuhl, die Füße etwa schulterbreit auseinander, die Zehen leicht nach außen gedreht.',
               'Setz dich nach hinten, bis du den Stuhl berührst. Drück dann den Boden weg und steh auf. Mach 2 oder 3 Sätze mit 8 bis 10 Wiederholungen.',
               'Wenn sich das sicher anfühlt, nimm den Stuhl weg. Halte als Nächstes eine leichte Kurzhantel vor der Brust, wie beim Goblet Squat.'],
        faqs=[('Dürfen meine Knie bei der Kniebeuge über die Zehen hinausgehen?',
               'Ja, das dürfen sie. Wichtig ist, dass sie in dieselbe Richtung zeigen wie die Zehen und der ganze Fuß am Boden bleibt. Wie weit sie nach vorn wandern, hängt von deinen Beinen und Sprunggelenken ab.'),
              ('Warum fallen meine Knie bei der Kniebeuge nach innen?',
               'Oft ist das Gewicht zu schwer, oder die Füße knicken nach innen. Nimm weniger Gewicht, lass den ganzen Fuß am Boden und drück die Knie nach außen, als würdest du ein Band dehnen.'),
              ('Warum heben bei der Kniebeuge meine Fersen ab?',
               'Steife Sprunggelenke sind ein häufiger Grund. Stell die Fersen vorerst auf dünne Hantelscheiben und mach die Sprunggelenke vor den Kniebeugen mit der Knee-to-Wall Ankle Mobilization beweglicher.')]),
    'bracing': dict(
        title='Rumpfspannung aufbauen: Bracing in Röntgenansicht | MUSQ',
        h1='Rumpfspannung aufbauen (Bracing)',
        desc='Rumpfspannung (Bracing) von innen: Rippen über der Hüfte, rundum einatmen, Taille anspannen, langsam ausatmen. Richtig und falsch an Knochen und Muskeln.',
        intro='Rumpfspannung, im Gym auch Bracing genannt, hält deinen Rücken unter Last ruhig. Du atmest rund um die Taille ein und spannst sie an, als würde dir gleich jemand in den Bauch boxen. So wird die Wirbelsäule von allen Seiten gestützt.',
        steps=['Steh aufrecht, die Rippen über der Hüfte, und leg die Hände um deine Taille.',
               'Atme so ein, dass deine Hände vorn, an den Seiten und hinten nach außen gehen. Spann dann die Taille gegen die Hände an.',
               'Atme langsam aus, die Taille bleibt dabei fest. Mach das fünf Atemzüge lang. Bau danach vor jeder Wiederholung dieselbe Spannung auf.'],
        faqs=[('Ist Bracing dasselbe wie Bauch einziehen?',
               'Nein, es ist fast das Gegenteil. Ziehst du den Bauch ein, wird die Taille schmaler, und der Rücken verliert seinen Halt. Beim Bracing drückt die Taille rundherum gleichmäßig nach außen.'),
              ('Soll ich beim Heben die Luft anhalten?',
               'Das musst du nicht. Halte die Spannung und atme bei der Anstrengung langsam aus. Bei Bluthochdruck, einer Herzerkrankung oder in der Schwangerschaft gilt: Halte unter Last nie die Luft an.'),
              ('Für welche Übungen brauche ich Rumpfspannung?',
               'Jede schwere Übung beginnt damit: Kniebeugen, Kreuzheben, Drücken und Rudern. Mit der Plank kannst du die Rumpfspannung einfach und ganz ohne Gewicht üben.')]),
    'hip-hinge': dict(
        title='Hip Hinge: richtig und falsch in Röntgenansicht | MUSQ',
        h1='Hip Hinge lernen: aus der Hüfte beugen',
        desc='Lerne den Hip Hinge am bewegten Skelett: aus der Hüfte beugen, Po nach hinten schieben, Rücken gerade, Schienbeine aufrecht. Danach kommt die Stange dazu.',
        intro='Mit dem Hip Hinge, dem Beugen aus der Hüfte, hebst du etwas vom Boden auf, ohne den Rücken rund zu machen. Der Po geht nach hinten, die Knie bleiben leicht gebeugt, und du spürst es hinten in den Oberschenkeln statt im unteren Rücken.',
        steps=['Stell dich mit dem Rücken zu einer Wand, einen kleinen Schritt davor.',
               'Schieb den Po nach hinten, bis er die Wand berührt. Halte den Rücken gerade und die Schienbeine fast senkrecht.',
               'Spann den Po an und richte dich auf. Mach 2 oder 3 Sätze mit 10 Wiederholungen und geh etwas weiter von der Wand weg, wenn es leichter wird.'],
        faqs=[('Was unterscheidet den Hip Hinge von der Kniebeuge?',
               'Beim Hip Hinge geht der Po nach hinten, und die Knie sind nur leicht gebeugt. Bei der Kniebeuge beugen sich Hüfte und Knie gemeinsam, und du gehst zwischen deinen Füßen in die Hocke.'),
              ('Wie weit soll ich mich beim Hip Hinge vorbeugen?',
               'Stopp, wenn es hinten in den Oberschenkeln zieht. Weiter nach unten kommst du dann meist nur mit rundem Rücken, nicht mehr aus der Hüfte.'),
              ('Woran merke ich, dass mein Rücken rund wird?',
               'Halte einen Stock so am Rücken entlang, dass er Kopf, oberen Rücken und Steißbein berührt. Löst er sich beim Beugen von einem der drei Punkte, ist dein Rücken rund geworden.')]),
    'push-forward': dict(
        title='Liegestütz und Bankdrücken: Technik in Röntgenansicht | MUSQ',
        h1='Nach vorn drücken: Liegestütz und Bankdrücken',
        desc='Liegestütze und Bankdrücken in einem Film: Körper gerade, Bauch und Po fest, Ellbogen bei 45–60 Grad. Dazu die Fehler: Der Po sackt ab, die Ellbogen stehen ab.',
        intro='Eine Tür aufdrücken, ein Liegestütz, Bankdrücken: Das ist alles dieselbe Bewegung. Brust, vordere Schultern und Trizeps drücken, und der Winkel deiner Ellbogen entscheidet, wie sich deine Schultern dabei anfühlen.',
        steps=['Stütz dich mit den Händen an einer Wand oder auf einer Bank ab. Je höher deine Hände, desto leichter wird es.',
               'Bilde vom Kopf bis zu den Fersen eine Linie, spann Bauch und Po an und halte die Ellbogen 45 bis 60 Grad vom Körper weg.',
               'Drück dich weg und streck dich am Ende noch ein Stück weiter. Wenn du 10 saubere Wiederholungen schaffst, setz die Hände tiefer.'],
        faqs=[('Welcher Ellbogenwinkel ist bei Liegestützen und beim Bankdrücken am besten?',
               'Etwa 45 bis 60 Grad vom Körper weg. Stehen die Ellbogen im 90-Grad-Winkel gerade zur Seite, klemmt es im Schultergelenk.'),
              ('Warum sackt mein Po beim Liegestütz ab?',
               'Bauch und Po haben die Spannung verloren. Spann beide an, bevor du die Arme beugst. Sackt der Po trotzdem ab, stütz die Hände auf eine Bank, bis du die Linie halten kannst.'),
              ('Soll ich zuerst Liegestütze oder Bankdrücken lernen?',
               'Liegestütze. Dafür brauchst du keine Geräte, und du lernst denselben Ellbogenwinkel. Bankdrücken ist dieselbe Bewegung, nur auf dem Rücken liegend.')]),
    'push-overhead': dict(
        title='Schulterdrücken: Ellbogen und Rücken in Röntgenansicht | MUSQ',
        h1='Über Kopf drücken: Schulterdrücken',
        desc='Schulterdrücken am bewegten Skelett: Unterarme senkrecht, Ellbogen 30 Grad nach vorn, Rumpf angespannt, und oben drehen sich die Schulterblätter mit hoch.',
        intro='Wenn du eine Kiste ins obere Regal stellst, machst du Schulterdrücken. Schultern und Trizeps drücken, und die Schulterblätter drehen sich mit den Armen nach oben, damit nichts klemmt.',
        steps=['Halte einen Besenstiel vor den Schlüsselbeinen, die Handgelenke über den Ellbogen.',
               'Bring die Ellbogen etwa 30 Grad nach vorn, spann den Rumpf an und drück den Stock gerade nach oben, immer über den Füßen.',
               'Streck dich am Ende ganz nach oben und senke den Stock dann langsam ab. Mach 2 oder 3 Sätze mit 10 Wiederholungen, bevor du ihn gegen eine Stange tauschst.'],
        faqs=[('Warum gehe ich beim Schulterdrücken ins Hohlkreuz?',
               'Meist ist das Gewicht zu schwer, oder die Rumpfspannung fehlt. Nimm weniger Gewicht, spann Po und Rumpf an und drück erst dann.'),
              ('Wo gehören die Ellbogen beim Schulterdrücken hin?',
               'Ein Stück vor den Körper, etwa 30 Grad nach vorn, die Unterarme senkrecht. Drückst du vor dem Kopf und wandern die Ellbogen dabei hinter die Schultern, klemmt es im Schultergelenk.'),
              ('Soll ich beim Schulterdrücken oben die Schultern hochziehen?',
               'Streck dich am Ende ganz nach oben, damit sich die Schulterblätter mit den Armen nach oben drehen. Beginne das Drücken aber nicht mit hochgezogenen Schultern: Lass sie unten, bis die Arme auf dem Weg nach oben sind.')]),
    'pull-toward-you': dict(
        title='Rudern für den Rücken: Technik in Röntgenansicht | MUSQ',
        h1='Zum Körper ziehen: Rudern',
        desc='Rudern von hinten gesehen: aufrecht sitzen, erst die Schulterblätter, dann die Arme, langsam zurück. Ziehen nur die Arme, geht der Rücken leer aus.',
        intro='Wenn du eine Tür zuziehst, machst du dieselbe Bewegung wie bei jeder Ruderübung im Gym. Die Schulterblätter fangen an, die Arme bringen den Zug zu Ende. Durch diese Reihenfolge landet die Arbeit im Rücken.',
        steps=['Befestige ein Band auf Brusthöhe, halte es mit gestreckten Armen und sitz oder steh aufrecht.',
               'Zieh die Schulterblätter zusammen, ohne die Ellbogen zu beugen. Mach 8 dieser kleinen Züge.',
               'Jetzt kommen die Arme dazu: erst die Schulterblätter, dann die Ellbogen nach hinten. Lass die Schulterblätter auf dem Rückweg langsam nach vorn gleiten.'],
        faqs=[('Warum spüre ich Rudern in den Armen und nicht im Rücken?',
               'Deine Ellbogen beugen sich, bevor sich die Schulterblätter bewegen. Nimm weniger Gewicht und beginne jede Wiederholung mit den Schulterblättern, als würdest du einen Stift dazwischen festhalten.'),
              ('Darf ich mich beim Rudern zurücklehnen?',
               'Eine leichte Neigung ist okay. Vor- und Zurückschaukeln ist es nicht, denn dann macht der untere Rücken die Arbeit.'),
              ('Wohin soll ich beim Rudern ziehen?',
               'Zum Bauch oder zu den unteren Rippen, die Ellbogen gehen dabei gerade nach hinten.')]),
    'pull-down': dict(
        title='Latziehen und Klimmzüge: Technik in Röntgenansicht | MUSQ',
        h1='Nach unten ziehen: Latziehen und Klimmzug',
        desc='Latziehen: erst Schulterblätter nach unten, 10–30° zurücklehnen, Stange zur oberen Brust, langsam zurück. Im Film: Latissimus bei der Arbeit, zwei häufige Fehler.',
        intro='Ob du einen Rollladen herunterziehst, am Latzug trainierst oder Klimmzüge machst, der Anfang ist immer derselbe: Die Schulterblätter gehen nach unten, bevor sich die Arme beugen. Dann zieht der Latissimus deine Ellbogen Richtung hintere Hosentaschen.',
        steps=['Häng dich an eine Stange oder halte die Stange am Latzug mit gestreckten Armen.',
               'Zieh die Schultern weg von den Ohren, ohne die Ellbogen zu beugen, und lass sie wieder steigen. Mach das 8-mal.',
               'Zieh danach ganz durch: erst die Schulterblätter, dann die Ellbogen Richtung hintere Hosentaschen, die Stange zur oberen Brust.'],
        faqs=[('Soll ich die Stange beim Latziehen hinter den Nacken ziehen?',
               'Zieh sie vor dem Körper zur oberen Brust. Ziehst du sie hinter den Nacken, geraten die Schultern in eine belastende Position, und du hast nichts davon.'),
              ('Wie weit soll ich mich beim Latziehen zurücklehnen?',
               'Etwa 10 bis 30 Grad, aus der Hüfte und mit geradem Rücken. Während die Stange nach unten kommt, kannst du dich noch etwas weiter zurücklehnen, aber starte die Wiederholung nicht mit Schwung.'),
              ('Ich schaffe noch keinen Klimmzug. Was soll ich trainieren?',
               'Mit dem Lat Pulldown (Latziehen) lernst du denselben Bewegungsweg mit weniger als deinem Körpergewicht. Beginne auch dort jede Wiederholung mit den Schulterblättern und steigere das Gewicht langsam.')]),
    'lunge': dict(
        title='Ausfallschritte richtig machen, in Röntgenansicht | MUSQ',
        h1='Ausfallschritte richtig machen',
        desc='Ausfallschritte: Füße auf zwei Schienen, gerade nach unten wie im Aufzug, über die vordere Ferse hoch. Sieh am Skelett, warum du wackelst und wo die Last liegt.',
        intro='Ein Ausfallschritt ist Hinknien und wieder Aufstehen, ein Bein nach dem anderen. Po und vorderer Oberschenkel machen die Arbeit, und der Abstand zwischen deinen Füßen entscheidet, ob du wackelst.',
        steps=['Halte dich an einer Wand oder einem Rack fest. Setz einen Fuß nach hinten und lass die Füße hüftbreit auseinander, wie auf zwei Schienen.',
               'Geh gerade nach unten, bis das hintere Knie knapp über dem Boden ist. Die Brust bleibt aufrecht.',
               'Drück dich über die vordere Ferse hoch. Mach 8 pro Seite und probier es dann, ohne dich festzuhalten.'],
        faqs=[('Warum verliere ich bei Ausfallschritten das Gleichgewicht?',
               'Wahrscheinlich stehen deine Füße auf einer Linie, wie auf einem Drahtseil. Halte sie beim Schritt hüftbreit auseinander.'),
              ('Sind Ausfallschritte nach hinten schonender für die Knie?',
               'Ein Schritt nach hinten schont die Knie mehr als einer nach vorn. Deshalb ist er ein guter erster Ausfallschritt.'),
              ('Wie tief soll ich beim Ausfallschritt gehen?',
               'Bis das hintere Knie knapp über dem Boden ist. Ist dir das noch zu tief, stopp weiter oben und lass die vordere Ferse unten.')]),
    'rotation': dict(
        title='Rumpfrotation: richtig drehen, in Röntgenansicht | MUSQ',
        h1='Richtig drehen: die Rumpfrotation',
        desc='Rumpfrotation: erst aufrichten, dann Becken und Schultern gemeinsam drehen, die hintere Ferse hebt ab. Sieh, was belastet wird, wenn das Becken starr bleibt.',
        intro='Wenn du dich drehst, um jemandem neben dir etwas zu geben, ist das eine Rotation. Becken, Rumpf und hintere Ferse drehen sich gemeinsam, und die seitlichen Bauchmuskeln sind die Bremse.',
        steps=['Steh aufrecht, die Arme gerade nach vorn gestreckt, die Hände zusammen.',
               'Dreh Becken und Schultern gemeinsam zu einer Seite. Lass die hintere Ferse dabei abheben und mitdrehen.',
               'Komm langsam zurück und wechsle die Seite. Mach 8 in jede Richtung, dann probier es mit leichtem Gewicht am Kabelzug.'],
        faqs=[('Soll mein Becken beim Drehen ruhig bleiben?',
               'Nicht, wenn du dich im Stehen mit Gewicht drehst: Bleibt das Becken starr, trägt der untere Rücken die ganze Belastung. Anders ist es bei den kleinen Drehungen zum Aufwärmen, etwa der Standing Trunk Rotation: Dort gibt es keine Last, und die Drehung kommt aus dem Brustkorb.'),
              ('Warum soll ich mich vor dem Drehen aufrichten?',
               'Drehst du dich unter Last mit rundem Rücken, werden die Bandscheiben gestaucht und verdreht. Richte dich erst ganz auf, als zöge ein Faden deinen Kopf nach oben, und dreh dich dann.'),
              ('Welche Muskeln drehen den Rumpf?',
               'Die seitlichen Bauchmuskeln, auch schräge Bauchmuskeln genannt. Weil sie die Drehung auch abbremsen, sollte der Rückweg so langsam sein wie der Hinweg.')]),
    'carry': dict(
        title='Farmers Walk: Ausführung und Fehler in Röntgenansicht | MUSQ',
        h1='Gewichte richtig tragen',
        desc='Farmers Walk: aufrecht, Schultern unten, kurze, gleichmäßige Schritte. Sieh, was eine schwere Tasche mit der Wirbelsäule macht und welche Muskeln dich halten.',
        intro='Auch den Einkauf nach Hause zu tragen ist eine Übung. Bleiben die Schultern unten und der Körper kerzengerade, arbeiten Griff, Bauch und oberer Rücken bei jedem Schritt.',
        steps=['Nimm in jede Hand ein Gewicht. Steh vor dem ersten Schritt aufrecht und lass die Schultern sinken.',
               'Geh 20 bis 30 Sekunden mit kurzen, gleichmäßigen Schritten und halte die Gewichte ruhig.',
               'Mach eine Pause und wiederhole das dreimal. Trag später nur auf einer Seite ein Gewicht und bleib genauso aufrecht.'],
        faqs=[('Wie schwer sollten die Gewichte beim Farmers Walk sein?',
               'So schwer, dass die letzten Schritte für deinen Griff hart werden, und so leicht, dass du aufrecht bleibst. Neigst du dich zur Seite, ziehst du die Schultern hoch oder schwingen die Gewichte, nimm weniger.'),
              ('Was trainiert der Farmers Walk (Farmer’s Carry)?',
               'Deinen Griff und die Unterarme, den oberen Rücken, den Bauch und die Beine. Mit nur einem Gewicht arbeiten die Bauchmuskeln der anderen Seite am stärksten, um dich aufrecht zu halten.'),
              ('Soll ich beim Tragen die Schultern hochziehen?',
               'Nein. Mit hochgezogenen Schultern und rundem Rücken ermüden Nacken und oberer Rücken zuerst. Lass die Schultern sinken und halte die Brust offen.')]),
}

ZONES = {
    'warm-up': dict(
        title='Aufwärmen vor dem Krafttraining: 14 Übungen in 3D | MUSQ',
        h1='Dynamische Aufwärmübungen',
        desc='14 dynamische Aufwärmübungen: Beinschwünge, Armkreisen, Hip Hinge, Katze-Kuh und mehr. Sieh dir jede am 3D-Modell an und stell dein Aufwärmprogramm zusammen.',
        intro='Übungen, bei denen du in Bewegung bleibst, wärmen die Gelenke und Muskeln auf, die du gleich belastest. Such dir vier bis sechs aus, die zum heutigen Training passen, und nimm dir für jede 30 bis 60 Sekunden.',
        faqs=[('Wie lange sollte das Aufwärmen dauern?',
               'Für die meisten Trainings reichen fünf bis zehn Minuten: ein paar Aufwärmübungen, dann ein oder zwei leichte Sätze deiner ersten Übung.'),
              ('Welche Aufwärmübungen passen vor Kniebeugen?',
               'Hip Hinge, Knee-to-Wall Ankle Mobilization, Adductor Rock-Back und Lateral Leg Swings wecken Hüfte, Sprunggelenke und innere Oberschenkel auf. Mach danach einen leichten Satz Kniebeugen.'),
              ('Welche Aufwärmübungen passen vor Druckübungen?',
               'Arm Circles, Wall Angels und Open Book öffnen die Brust und bringen die Schultern in Bewegung. Drück danach die leere Stange oder leichte Kurzhanteln.')]),
    'shoulders': dict(
        title='Nacken und Schultern dehnen: 4 Übungen in 3D | MUSQ',
        h1='Nacken und Schultern dehnen',
        desc='Vier Dehnübungen für Nacken, oberen Trapezmuskel, hintere Schultern und Rotatorenmanschette in 3D, mit Tipps, Haltezeiten und dem Muskel, den du spüren sollst.',
        intro='Für die Stellen, die sich am Schreibtisch und nach dem Training verspannen: den Nacken hinten und an den Seiten, die Rückseite der Schulter und die Rotatorenmanschette. Beweg dich langsam und nimm am Nacken nur ganz wenig Kraft.',
        faqs=[('Wie stark soll ich beim Dehnen des Nackens ziehen?',
               'So gut wie gar nicht. Leg die Hand auf den Kopf und lass ihr Gewicht arbeiten. Die Dehnung soll sanft sein, nie stechen und nie kribbeln.'),
              ('Kann ich meinen Nacken jeden Tag dehnen?',
               'Ja, sanft gehaltene Dehnungen von 30 Sekunden sind jeden Tag in Ordnung. Wenn die Schmerzen über Wochen bleiben oder in einen Arm ziehen, lass das ärztlich abklären.'),
              ('Wann sollte ich die Schultern dehnen?',
               'Nach dem Training oder an einem Ruhetag. Vor dem Drücken nimm Übungen, bei denen du in Bewegung bleibst, etwa Arm Circles und Wall Angels.')]),
    'chest-arms': dict(
        title='Brust, Bizeps, Trizeps und Unterarme dehnen in 3D | MUSQ',
        h1='Brust und Arme dehnen',
        desc='Brust und Arme dehnen: fünf Übungen für Brust, vordere Schultern, Bizeps, Trizeps und Unterarme am bewegten 3D-Modell, mit Tipps, Haltezeiten und Zielmuskel.',
        intro='Nach einem Push- oder Pull-Tag fühlen sich Brust und Arme als Erstes verkürzt an. Für Brust und Bizeps brauchst du nur einen Rack-Pfosten, den Rest kannst du überall machen.',
        faqs=[('Warum spüre ich die Brustdehnung vorn in der Schulter?',
               'Wahrscheinlich ist dein Ellbogen zu hoch, oder du hast dich zu weit weggedreht. Halte den Ellbogen auf Schulterhöhe und dreh dich etwas weniger weit, dann wandert die Dehnung in die Brust.'),
              ('Wie dehne ich meine Unterarme nach Zugübungen?',
               'Mit dem Wrist Flexor & Extensor Stretch: Arm strecken, Finger zurückziehen, dann das Handgelenk beugen, die Handfläche zu dir. Mach beide Arme.'),
              ('Soll ich die Brust vor dem Bankdrücken dehnen?',
               'Nicht mit lange gehaltenen Dehnungen. Wärm dich mit Arm Circles und ein paar leichten Sätzen auf und dehn die Brust danach.')]),
    'back-core': dict(
        title='Rücken dehnen: Latissimus, oberer und unterer Rücken | MUSQ',
        h1='Rücken und Rumpf dehnen',
        desc='Rücken dehnen in 3D: zehn Übungen für Latissimus, oberen und unteren Rücken, Bauch und Seiten, von Kindhaltung, Kobra und Nadelöhr bis zum Hängen an der Stange.',
        intro='Mit diesen zehn Übungen dehnst du die Muskeln, die nach Rudern, Latziehen und Kreuzheben verspannt sind. Beginne auf der Matte mit Child’s Pose und Thread the Needle und nimm dann für den Latissimus eine Bank, eine Stange oder das Rack.',
        faqs=[('Welche Dehnübung ist gut bei einem verspannten unteren Rücken?',
               'Double Knee-to-Chest und Child’s Pose. Bei beiden wird der untere Rücken sanft rund, ganz ohne Last. Wenn Schmerzen in ein Bein ziehen oder immer wiederkommen, hör auf und lass das ärztlich abklären.'),
              ('Wie dehne ich den Latissimus?',
               'Streck die Arme über den Kopf und setz den Po nach hinten, wie beim Kneeling Bench Lat Stretch und beim Racked-Bar Lat Stretch. Für eine Seite nach der anderen nimm Child’s Pose with Side Reach.'),
              ('Wie lange soll ich an einer Stange hängen?',
               'Beginne mit 10 bis 20 Sekunden und steigere die Zeit langsam. Greif die Stange von einer Stufe aus, statt zu springen, und halte die Schultern leicht angespannt.')]),
    'glutes': dict(
        title='Gesäß und Hüfte dehnen: Taube, Figur 4 und 90/90 | MUSQ',
        h1='Gesäß und Hüfte dehnen',
        desc='Po und äußere Hüfte dehnen, im Liegen, Sitzen und Stehen: sieben Übungen am bewegten 3D-Modell, darunter Taube, Figur 4, 90/90 und Drehungen der Wirbelsäule.',
        intro='Nach Kniebeugen, Hip Thrusts und langen Tagen im Sitzen fühlt sich der Po verspannt an. Nimm die Dehnung, für die du gerade Platz hast: auf einer Matte, auf einer Bank oder im Stehen neben einer Wand.',
        faqs=[('Bei der Pigeon Pose tut mir das Knie weh. Was kann ich stattdessen machen?',
               'Den Figure-4 Glute Stretch, auf dem Rücken liegend. Er dehnt dieselben Muskeln und bringt kein Gewicht auf das Knie.'),
              ('Kann ich den Po am Schreibtisch dehnen?',
               'Ja. Der Seated Figure-4 Stretch klappt auf jedem festen Stuhl: Knöchel über den anderen Oberschenkel legen, Rücken gerade, aus der Hüfte nach vorn beugen.'),
              ('Wie oft sollte ich die Hüfte dehnen?',
               'Zwei oder drei Tage pro Woche sind ein guter Anfang, 30 Sekunden pro Seite, ein bis drei Durchgänge. Auch jeden Tag ist in Ordnung, solange es angenehm bleibt.')]),
    'hip-flexors': dict(
        title='Hüftbeuger und Quadrizeps dehnen: 3 Übungen in 3D | MUSQ',
        h1='Hüftbeuger und Quadrizeps dehnen',
        desc='Hüftbeuger dehnen im Halbkniestand, Quadrizeps dehnen im Stehen und der Couch Stretch: am bewegten 3D-Modell, mit Tipps, die dich vor dem Hohlkreuz bewahren.',
        intro='Stundenlanges Sitzen und viele Kniebeugen machen die Vorderseite der Hüfte steif. Mit diesen drei Übungen dehnst du Hüftbeuger und Quadrizeps. Spann zuerst den Gesäßmuskel des Beins an, das du dehnst, und geh dann nach vorn.',
        faqs=[('Warum spüre ich die Hüftbeuger-Dehnung im unteren Rücken?',
               'Dein Rücken geht ins Hohlkreuz, statt dass sich die Hüfte öffnet. Richte das Becken auf, spann den Gesäßmuskel des hinteren Beins an und geh etwas weniger weit nach vorn.'),
              ('Welche Hüftbeuger-Dehnung eignet sich am besten für den Einstieg?',
               'Der Half-Kneeling Hip Flexor Stretch. Der Couch Stretch ist der stärkste der drei, heb ihn dir für später auf.'),
              ('Beim Knien tut mir das Knie weh. Was hilft?',
               'Leg ein Polster oder ein gefaltetes Handtuch darunter oder nimm stattdessen den Standing Quad Stretch.')]),
    'adductors': dict(
        title='Adduktoren dehnen: Schmetterling, Frosch und Grätsche | MUSQ',
        h1='Innere Oberschenkel dehnen',
        desc='Adduktoren dehnen mit sechs Übungen, vom sanften Schmetterling bis zum Frosch und zur tiefen Hocke: am bewegten 3D-Modell, mit Tipps und Haltezeiten.',
        intro='Bewegliche Adduktoren, die Muskeln an der Innenseite der Oberschenkel, geben deinen Knien in der Kniebeuge Platz, den Zehen zu folgen. Beginne mit dem Butterfly Stretch und dem Standing Side Lunge Stretch. Fühlen sich die beiden leicht an, geh zu Frog und Straddle über.',
        faqs=[('Hilft es bei der Kniebeuge, die Adduktoren zu dehnen?',
               'Das kann helfen. Wenn deine Knie nach innen fallen oder du nicht tief in die Hocke kommst, können steife Adduktoren einer der Gründe sein. Mit dem Deep Squat Hold übst du genau diese tiefe Position.'),
              ('Soll ich beim Butterfly Stretch die Knie nach unten drücken?',
               'Nein. Sitz aufrecht und lass sie von selbst sinken. Wenn du drückst, spannen sich die Muskeln dagegen an.'),
              ('Wie taste ich mich an den Frog Stretch heran?',
               'Beginne mit den Knien enger zusammen und schieb den Po dann langsam nach hinten. Leg auf hartem Boden ein Handtuch unter die Knie.')]),
    'hamstrings': dict(
        title='Oberschenkelrückseite dehnen: 6 Übungen in 3D | MUSQ',
        h1='Beinbeuger dehnen',
        desc='Beinbeuger dehnen im Liegen, Sitzen und Stehen: sechs Übungen am bewegten 3D-Modell. Beuge dich aus der Hüfte, dann spürst du es in den Beinen statt im Rücken.',
        intro='Die Beinbeuger an der Rückseite der Oberschenkel dehnst du, indem du dich aus der Hüfte beugst, nicht mit rundem Rücken. Halte den Rücken bei allen sechs Übungen lang, dann spürst du die Dehnung, ohne weit nach vorn zu greifen.',
        faqs=[('Welche Beinbeuger-Dehnung eignet sich am besten für den Einstieg?',
               'Der Supine Hamstring Stretch. Du liegst auf dem Rücken, ein Gurt hält deinen Fuß, und der Boden hält deinen Rücken gerade.'),
              ('Soll das Knie beim Dehnen der Beinbeuger gestreckt sein?',
               'Gestreckt oder leicht gebeugt, beides geht. Zieht es in der Kniekehle statt im Muskel, beuge das Knie ein wenig.'),
              ('Warum fühlen sich meine Beinbeuger immer verspannt an?',
               'Manchmal sind sie eher müde oder schwach als verkürzt. Dehn sie nach dem Training und trainiere sie über ihre volle Länge, mit Übungen wie dem Romanian Deadlift.')]),
    'calves': dict(
        title='Waden dehnen: 3 Übungen für Waden und Schienbeine | MUSQ',
        h1='Waden und Schienbeine dehnen',
        desc='Waden dehnen an Wand und Stufe, Schienbeine an der Bank, am bewegten 3D-Modell. Mit beweglichen Sprunggelenken kommst du tiefer in die Hocke, Fersen am Boden.',
        intro='Steife Waden ziehen dir in der Kniebeuge die Fersen vom Boden. Zwei dieser Übungen dehnen die Waden, die dritte dehnt die Vorderseite des Schienbeins.',
        faqs=[('Waden dehnen mit gestrecktem oder mit gebeugtem Knie?',
               'Mit gestrecktem Knie dehnst du den großen Wadenmuskel, mit gebeugtem den tieferen darunter. Mach den Wall Calf Stretch auf beide Arten, wenn deine Sprunggelenke steif sind.'),
              ('Wie oft sollte ich die Waden dehnen?',
               'Jeden Tag ist in Ordnung: 30 Sekunden pro Seite, ein bis drei Durchgänge. Am besten lockern sie sich, wenn du warm bist.'),
              ('Helfen Wadendehnungen bei der Kniebeuge?',
               'Wenn deine Fersen abheben, oft ja. Mach vor den Kniebeugen zusätzlich die Knee-to-Wall Ankle Mobilization.')]),
}

UI = {
    'A stretch feels tight, not sharp. If it hurts, ease off or stop.':
        'Eine Dehnung darf ziehen, aber nicht stechen. Tut es weh, geh etwas zurück oder hör auf.',
    'After you lift':
        'Nach dem Training',
    'Are the stretches in the app free?':
        'Sind die Dehnübungen in der App kostenlos?',
    'Back and core':
        'Rücken und Rumpf',
    'Basic Movement Patterns for Lifting: 10 X-Ray Lessons | MUSQ':
        'Grundbewegungen im Krafttraining: 10 Röntgen-Lektionen | MUSQ',
    'Basic movement patterns: common questions':
        'Grundbewegungen: häufige Fragen',
    'Before training, use drills that keep moving, such as leg swings and arm circles: they warm the joints you are about to load. Save the still holds for after, or for a rest day. A long hold right before heavy lifting can leave the muscle a little weaker for a while.':
        'Nimm vor dem Training Übungen, bei denen du in Bewegung bleibst, etwa Beinschwünge und Armkreisen: Das wärmt die Gelenke auf, die du gleich belastest. Heb dir die gehaltenen Dehnungen für danach oder für einen Ruhetag auf. Eine lange gehaltene Dehnung direkt vor schwerem Training kann den Muskel eine Zeit lang etwas schwächer machen.',
    'Before you lift':
        'Vor dem Training',
    'Calves and shins':
        'Waden und Schienbeine',
    'Chest and arms':
        'Brust und Arme',
    'Drag the lifter to turn it.':
        'Zieh am Modell, um es zu drehen.',
    'Easier ways into the moves. They come with MUSQ Premium and Pro.':
        'Leichtere Einstiege in die Bewegungen. Enthalten in MUSQ Premium und Pro.',
    'Exercise names stay in English.':
        'Die Übungsnamen bleiben auf Englisch.',
    'Exercises':
        'Übungen',
    'Exercises built on this move':
        'Übungen, die auf dieser Bewegung aufbauen',
    'Find the muscle that feels tight and watch the stretch on a moving 3D body. The orange muscle is the one you should feel.':
        'Such den Muskel, der sich verspannt anfühlt, und sieh dir die Dehnung am bewegten 3D-Modell an. Der orange Muskel ist der, den du spüren solltest.',
    'Footer':
        'Fußzeile',
    'Foundations':
        'Grundlagen',
    'Foundations · free x-ray course':
        'Grundlagen · kostenloser Kurs in Röntgenansicht',
    'Foundations · move {n} of {all}':
        'Grundlagen · Bewegung {n} von {all}',
    'Free 3D form guides':
        'Kostenlose 3D-Anleitungen',
    'Glutes and hips':
        'Gesäß und Hüfte',
    'Good after these lifts':
        'Gut nach diesen Übungen',
    'Good before these lifts':
        'Gut vor diesen Übungen',
    'Gym Stretches and Warm-Up Drills by Muscle, in 3D | MUSQ':
        'Dehnübungen & Aufwärmübungen nach Muskelgruppe, in 3D | MUSQ',
    'Hamstrings':
        'Beinbeuger',
    'Hip flexors and quads':
        'Hüftbeuger und Quadrizeps',
    'How long should I hold a stretch?':
        'Wie lange sollte ich eine Dehnung halten?',
    'How to practice it':
        'So übst du die Bewegung',
    'How to stretch':
        'So dehnst du richtig',
    'In a squat the knees and hips bend together and you sit down between your feet. In a hip hinge the hips travel back, the knees stay soft and the shins stay close to upright. The Back Squat is the first, the Romanian Deadlift the second.':
        'Bei der Kniebeuge beugen sich Knie und Hüfte gemeinsam, und du gehst zwischen deinen Füßen in die Hocke. Beim Hip Hinge schiebst du den Po nach hinten, die Knie bleiben leicht gebeugt und die Schienbeine fast senkrecht. Der Back Squat ist eine Kniebeuge, der Romanian Deadlift ein Hip Hinge.',
    'In the MUSQ app each lesson plays on a 3D body you can turn and zoom, and it opens the exercises built on the move. The course has {n} free lessons there.':
        'In der MUSQ-App läuft jede Lektion an einem 3D-Modell, das du drehen und heranzoomen kannst. Von dort öffnest du auch die Übungen, die auf der Bewegung aufbauen. In der App hat der Kurs {n} kostenlose Lektionen.',
    'In {n} languages':
        'In {n} Sprachen',
    'Inner thighs':
        'Innere Oberschenkel',
    'Learn the base move first':
        'Lerne zuerst die Grundbewegung',
    'Learn them in this order. Each has its own film, with the right form, the common mistake and a way to practice it.':
        'Lerne sie in dieser Reihenfolge. Jede hat ihren eigenen Film: Er zeigt die richtige Ausführung, den typischen Fehler und wie du die Bewegung üben kannst.',
    'MUSQ for iPhone and iPad':
        'MUSQ für iPhone und iPad',
    'MUSQ on {name}':
        'MUSQ auf {name}',
    'Main':
        'Hauptmenü',
    'Most holds in MUSQ last 30 seconds a side. Common guidelines for adults are 10 to 30 seconds, two to four times, on two or three days a week.':
        'In MUSQ hältst du die meisten Dehnungen 30 Sekunden pro Seite. Gängige Empfehlungen für Erwachsene liegen bei 10 bis 30 Sekunden, zwei- bis viermal, an zwei oder drei Tagen pro Woche.',
    'MUSQ is a free iPhone app with {n} gym exercises on a 3D lifter, x-ray lessons, stretches and a daily plan. Try {g} free 3D form guides here.':
        'MUSQ ist eine kostenlose iPhone-App mit {n} Fitnessübungen am 3D-Modell, Röntgen-Lektionen, Dehnübungen und Tagesplan. Probier hier {g} kostenlose 3D-Anleitungen aus.',
    'MUSQ on iPhone: {what}':
        'MUSQ auf dem iPhone: {what}',
    'MUSQ puts {n} exercises on a 3D lifter you can turn, teaches the basic moves in x-ray, and keeps your meals, steps and workouts on one page a day. Free to download.':
        'Mit MUSQ siehst du {n} Übungen an einem 3D-Modell, das du drehen kannst, lernst die Grundbewegungen in Röntgenansicht und hast deine Mahlzeiten, Schritte und Trainings jeden Tag auf einer Seite. Der Download ist kostenlos.',
    'MUSQ reads your steps, sleep and workouts if you allow it, and never writes to Apple Health.':
        'MUSQ liest deine Schritte, deinen Schlaf und deine Trainings, wenn du es erlaubst, und schreibt nie in Apple Health.',
    'More free lessons in the app':
        'Weitere kostenlose Lektionen in der App',
    'More stretches by muscle':
        'Weitere Dehnübungen nach Muskeln',
    'More than exercises':
        'Mehr als nur Übungen',
    'Moves you make every day':
        'Bewegungen, die du jeden Tag machst',
    'Neck and shoulders':
        'Nacken und Schultern',
    'Never into pain':
        'Nie in den Schmerz hinein',
    'Next move':
        'Nächste Bewegung',
    'Previous move':
        'Vorherige Bewegung',
    'Pull':
        'Ziehen',
    'Push':
        'Drücken',
    'Real screens from MUSQ on iPhone. Every exercise, the Foundations course, your plan and your log are free. What needs Premium or Pro says so.':
        'Echte Screenshots aus MUSQ auf dem iPhone. Jede Übung, der Grundlagenkurs, dein Plan und deine Einträge sind kostenlos. Wofür du Premium oder Pro brauchst, steht jeweils dabei.',
    'See all the stretches':
        'Alle Dehnübungen ansehen',
    'See how to do them':
        'Zur Anleitung',
    'See the whole app':
        'Die ganze App ansehen',
    'See what’s inside':
        'Das steckt drin',
    'Should I stretch before or after a workout?':
        'Soll ich vor oder nach dem Training dehnen?',
    'Show or hide the key tips':
        'Wichtigste Tipps ein- oder ausblenden',
    'Squat, bracing, hip hinge, push, pull, lunge, rotation and carry: ten short x-ray films show right and wrong form on the bones and muscles. Free from MUSQ.':
        'Kniebeuge, Rumpfspannung, Hip Hinge, Drücken, Ziehen, Ausfallschritt, Rotation, Tragen: richtig und falsch an Knochen und Muskeln, in zehn kostenlosen Röntgen-Clips.',
    'Squat, hip hinge, push, pull, lunge, rotation and carry, with a braced trunk under all of them. Push and pull each have two directions, forward and overhead, toward you and down, so this course counts ten moves.':
        'Kniebeuge, Hip Hinge, Drücken, Ziehen, Ausfallschritt, Rotation und Tragen, alle mit angespanntem Rumpf als Basis. Drücken und Ziehen haben je zwei Richtungen: Du drückst nach vorn und über Kopf, du ziehst zum Körper und nach unten. Deshalb zählt dieser Kurs zehn Bewegungen.',
    'Start here':
        'Hier geht’s los',
    'Start with the squat':
        'Mit der Kniebeuge starten',
    'Start with the warm-ups':
        'Mit dem Aufwärmen starten',
    'Step, turn, carry':
        'Schritt, Drehung, Tragen',
    'Stretch afterwards':
        'Danach dehnen',
    'Stretches':
        'Dehnübungen',
    'Stretches for the muscles you train':
        'Dehnübungen für die Muskeln, die du trainierst',
    'Stretching: common questions':
        'Dehnen: häufige Fragen',
    'Stuck on a move? Try a training tip':
        'Eine Bewegung klappt nicht? Probier einen Trainingstipp aus',
    'The app':
        'Die App',
    'The orange muscle is the one you should feel. A stretch feels tight, not sharp: if it hurts, ease off or stop.':
        'Der orange Muskel ist der, den du spüren solltest. Eine Dehnung darf ziehen, aber nicht stechen: Tut es weh, geh etwas zurück oder hör auf.',
    'The pictures show version {v}, which is on its way to the App Store.':
        'Die Bilder zeigen Version {v}, die gerade auf dem Weg in den App Store ist.',
    'The squat, then bracing, then the hip hinge. Together they teach you to load your legs and hips while your back stays straight, and the later moves build on that.':
        'Erst die Kniebeuge, dann die Rumpfspannung, dann den Hip Hinge. Zusammen bringen sie dir bei, Beine und Hüfte zu belasten, während der Rücken gerade bleibt. Darauf bauen die späteren Bewegungen auf.',
    'They come with MUSQ Pro, with a timer for each side and a 3D body you can turn. The exercises in 3D and the Foundations lessons are free.':
        'Die Dehnübungen gehören zu MUSQ Pro, mit einem Timer für jede Seite und einem 3D-Modell, das du drehen kannst. Die Übungen in 3D und die Lektionen im Grundlagenkurs sind kostenlos.',
    'Train with friends':
        'Mit Freunden trainieren',
    'Use the holds. Ease in, breathe slowly and stay for the time shown, then change sides.':
        'Nimm die gehaltenen Dehnungen. Geh langsam hinein, atme ruhig und bleib so lange wie angegeben, dann wechsle die Seite.',
    'Use the warm-up drills. Keep moving for the whole time instead of holding the end position.':
        'Nimm die Aufwärmübungen. Bleib die ganze Zeit in Bewegung, statt die Endposition zu halten.',
    'Warm-up drills':
        'Aufwärmübungen',
    'Watch it in x-ray':
        'Röntgen-Lektion ansehen',
    'Watch the ten moves':
        'Die zehn Bewegungen ansehen',
    'What are the basic movement patterns?':
        'Welche Grundbewegungen gibt es?',
    'What does the app add to these films?':
        'Was bietet die App zusätzlich zu diesen Filmen?',
    'What is the difference between a squat and a hip hinge?':
        'Was ist der Unterschied zwischen Kniebeuge und Hip Hinge?',
    'Which move should I learn first?':
        'Welche Bewegung sollte ich zuerst lernen?',
    'X-ray lesson, {s} seconds, free':
        'Röntgen-Lektion, {s} Sekunden, kostenlos',
    'X-ray view of the body: {name}':
        '{name}: der Körper in Röntgenansicht',
    'Yellow limbs show the common mistake right next to the correct form. With MUSQ Premium.':
        'Gelbe Arme und Beine zeigen den typischen Fehler direkt neben der richtigen Ausführung. Mit MUSQ Premium.',
    'You already make these moves: sitting down, picking up a bag, pushing a door. Learn them once and most gym lifts feel familiar. Each film shows the bones and the working muscles, right in green, wrong in amber.':
        'Diese Bewegungen machst du längst: dich hinsetzen, eine Tasche aufheben, eine Tür aufdrücken. Hast du sie einmal gelernt, kommen dir die meisten Übungen im Gym vertraut vor. Jeder Film zeigt die Knochen und die arbeitenden Muskeln, richtig in Grün, falsch in Bernsteingelb.',
    'basic moves in x-ray →':
        'Grundbewegungen in Röntgenansicht →',
    'exercises in 3D →':
        'Übungen in 3D →',
    'exercises use these moves':
        'Übungen nutzen diese Bewegungen',
    'minutes in all':
        'Minuten insgesamt',
    'on a moving 3D body':
        'am bewegten 3D-Modell',
    'short films':
        'kurze Filme',
    'stretches and warm-ups →':
        'Dehn- und Aufwärmübungen →',
    '{name} in x-ray: right and wrong form':
        '{name}: richtige und falsche Ausführung in Röntgenansicht',
    '{name} on a 3D body, stretching the {target}':
        '{name} am 3D-Modell, gedehnt: {target}',
    '{name}: common questions':
        '{name}: häufige Fragen',
    '{n} drills':
        '{n} Aufwärmübungen',
    '{n} exercises in 3D, x-ray lessons, guided stretches and one page a day for your meals, steps and workouts. MUSQ is free to download on iPhone and iPad.':
        '{n} Übungen in 3D, Röntgen-Lektionen, geführte Dehnübungen und für jeden Tag eine Seite mit deinen Mahlzeiten, Schritten und Trainings. MUSQ lädst du kostenlos auf iPhone und iPad.',
    '{n} key exercises, right here on the web: turn the lifter, slow the rep down and see exactly which muscles do the work.':
        '{n} wichtige Übungen, direkt hier im Browser: Dreh das Modell, verlangsame die Wiederholung und sieh genau, welche Muskeln die Arbeit machen.',
    '{n} stretches':
        '{n} Dehnübungen',
    '{n} stretches and warm-up drills':
        '{n} Dehn- und Aufwärmübungen',
    '{n} stretches and warm-up drills on a moving 3D body, sorted by muscle: neck, shoulders, chest, back, hips, hamstrings and calves, with cues and hold times.':
        '{n} Dehn- und Aufwärmübungen am bewegten 3D-Modell, nach Muskeln sortiert: Nacken, Schultern, Brust, Rücken, Hüfte, Beinbeuger und Waden, mit Tipps und Haltezeiten.',
    '{s} seconds':
        '{s} Sekunden',
    '{s} seconds each side':
        '{s} Sekunden pro Seite',
}
