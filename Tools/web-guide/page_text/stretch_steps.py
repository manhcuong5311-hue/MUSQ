"""How to do each stretch: the words of /stretches/<name>/ (English only, like the names; the other languages meet
the stretches on their muscle-group pages). Written from the films and the app's cues: keep both in agreement.

id: (why, three steps, two common mistakes)
"""

STEPS = {
    'marching-in-place': (
        'The simplest way to raise your pulse and loosen your hips before leg day.',
        ['Stand tall with your feet hip width apart.', 'Lift one knee almost to hip height and swing the opposite arm forward.',
         'Put the foot down softly and change legs in an even rhythm.'],
        ['Leaning back to get the knee higher.', 'Stamping your feet down.']),
    'arm-circles': (
        'Loosens the shoulders in every direction before a press or a row.',
        ['Stand tall with your arms at your sides.', 'Swing both arms in small circles and let them grow with every turn.',
         'Change direction halfway through.'],
        ['Arching your back as the arms go up.', 'Shrugging your shoulders.']),
    'standing-trunk-rotation': (
        'A small turn without weight that wakes up the obliques and the upper back.',
        ['Stand with your feet hip width apart and cross your arms over your chest.', 'Turn your chest to one side while your hips keep facing forward.',
         'Come back through the middle and turn to the other side.'],
        ['Turning your hips along with your chest.', 'Throwing yourself into the turn.']),
    'hip-hinge': (
        'The move behind every deadlift, done without weight. Your hips learn to travel back while your spine stays still.',
        ['Stand with your feet hip width apart and your knees soft.', 'Push your hips back and let your hands slide down your thighs, back flat.',
         'Stop when you feel your hamstrings, then squeeze your glutes to stand tall.'],
        ['Rounding your back to get lower.', 'Bending your knees so much that it becomes a squat.']),
    'knee-to-wall-ankle': (
        'Loosens the ankle so that your heels stay on the floor when you squat.',
        ['Face a wall with one foot a short step away from it and the other foot behind you.', 'Bend your front knee toward the wall, over your toes, with the heel down.',
         'Come back and repeat, then change legs. Move the foot farther from the wall as it gets easier.'],
        ['Letting the front heel lift.', 'Letting the knee fall inward.']),
    'front-back-leg-swings': (
        'Warms the hamstrings and the hip flexors in one movement. Good before squats and deadlifts.',
        ['Stand beside a rack and hold it with one hand.', 'Swing one leg forward and back from the hip.',
         'Start low, let the swing grow, then change legs.'],
        ['Rocking your upper body along with the leg.', 'Kicking higher than you can control.']),
    'lateral-leg-swings': (
        'Warms the inner thighs and the outer hips before squats and lunges.',
        ['Stand facing a racked bar and hold it for balance.', 'Swing one leg across your body, then out to the side.',
         'Keep your hips facing the bar, let the swing grow, then change legs.'],
        ['Turning your hips with the leg.', 'Leaning sideways to swing higher.']),
    'reverse-lunge-reach': (
        'Opens the hip flexors and the lats at the same time. A good last drill before leg day.',
        ['Stand tall, then step one foot back into a lunge.', 'Reach both arms overhead and squeeze the glute of the back leg.',
         'Push through your front heel to come back, then change legs.'],
        ['Arching your lower back while you reach.', 'Letting the front knee fall inward.']),
    'worlds-greatest': (
        'Hips, trunk and chest in one drill, which is how it earned its name.',
        ['Take a long step forward and put the opposite hand on the mat beside your front foot. Keep the back knee off the mat.', 'Turn your chest toward the front leg and reach that arm to the ceiling.',
         'Bring the hand back down and repeat, then change sides.'],
        ['Dropping the back knee or the hips.', 'Turning your hips instead of your chest.']),
    'adductor-rock-back': (
        'Stretches the inner thigh of the straight leg and gets your hips ready for wide squats.',
        ['Kneel on your hands and one knee, with the other leg straight out to the side.', 'Rock your hips back toward your heel, back flat.',
         'Rock forward again. Keep moving for the whole time, then change legs.'],
        ['Rounding your lower back at the end.', 'Bending the knee of the straight leg.']),
    'cat-cow': (
        'Moves the whole spine gently in both directions. It fits the start of any workout, and stiff mornings.',
        ['Kneel on your hands and knees, hands under your shoulders, knees under your hips.', 'Breathe in, let your belly drop and lift your chest.',
         'Breathe out and round your back toward the ceiling.'],
        ['Rushing instead of following your breath.', 'Bending your elbows to move your body.']),
    'open-book': (
        'Opens the chest and turns the upper back while your lower back rests. Useful before presses and after a day at a desk.',
        ['Lie on your side with a pillow under your head, knees bent and together, arms straight in front of you.', 'Lift the top arm and open it to the other side. Let your chest and head follow.',
         'Come back slowly and repeat, then change sides.'],
        ['Letting the knees slide apart.', 'Forcing the arm down to the floor.']),
    'lower-trunk-rotation': (
        'A gentle turn for the lower back, lying down, with no load on the spine.',
        ['Lie on your back with your knees bent and together, arms out to the sides.', 'Let both knees roll slowly to one side.',
         'Bring them back to the middle and roll to the other side.'],
        ['Lifting a shoulder off the mat.', 'Letting your knees drop fast.']),
    'wall-angels': (
        'Opens the chest and lets the shoulder blades move freely as your arms go up. A good drill before any press.',
        ['Stand with your back against a wall, arms bent in a W, hands on the wall.', 'Slide your hands up until your arms make a Y.',
         'Slide back down to the W. Your head, upper back and hands stay on the wall.'],
        ['Arching your lower back to reach higher.', 'Letting your hands come off the wall.']),
    'cross-body-shoulder': (
        'Stretches the back of the shoulder, a part that every row works.',
        ['Stand tall and bring one arm across your chest.', 'Hold the upper arm with your other arm and pull it gently closer.',
         'Keep the shoulder down, breathe, then change sides.'],
        ['Shrugging the shoulder toward your ear.', 'Pulling on the elbow joint instead of the upper arm.']),
    'neck-side-bend': (
        'For the side of the neck, which tightens at a desk and after heavy carries.',
        ['Stand or sit tall with both shoulders relaxed.', 'Tilt your head toward one shoulder and rest the hand of that side on your head.',
         'Let the weight of the hand do the work. Breathe, then change sides.'],
        ['Pulling hard on your head.', 'Lifting the shoulder on the stretched side.']),
    'standing-sleeper': (
        'Stretches the rotator cuff at the back of the shoulder, standing up.',
        ['Lean one shoulder against a post, upper arm straight out in front of you, elbow bent 90 degrees.', 'With your other hand, press the wrist down slowly.',
         'Stop at a mild stretch in the back of the shoulder. Hold, then change sides.'],
        ['Forcing the wrist down.', 'Letting the shoulder roll away from the post.']),
    'neck-flexion': (
        'Lengthens the back of the neck after hours in front of a screen.',
        ['Stand tall and tuck your chin.', 'Lower your head slowly toward your chest.',
         'Rest your hands on the back of your head and breathe. Their weight is enough.'],
        ['Pulling your head down with your hands.', 'Slumping with your whole upper back.']),
    'rack-chest-stretch': (
        'The stretch for after the bench press. The rack holds your arm while you turn.',
        ['Stand beside an upright and put your forearm on it, elbow at shoulder height.', 'Turn your chest gently away from the arm.',
         'Hold when you feel it across the chest, then change sides.'],
        ['Raising the elbow above your shoulder.', 'Turning until the front of the shoulder hurts.']),
    'overhead-triceps': (
        'Lengthens the back of the upper arm after pushdowns, dips and presses.',
        ['Reach one arm up and bend the elbow, so that the hand goes down your back.', 'Put your other hand on the elbow and ease it back.',
         'Stand tall and hold, then change arms.'],
        ['Arching your lower back.', 'Pushing your head forward with the arm.']),
    'rack-biceps': (
        'Opens the front of the upper arm after curls and pull-ups.',
        ['Stand beside an upright and put your palm on it, arm straight.', 'Turn your body slowly away from the arm.',
         'Hold when you feel it in the biceps, then change sides.'],
        ['Bending the elbow.', 'Turning too fast.']),
    'wrist-flexor-extensor': (
        'For forearms that feel tight after pull-ups, rows and deadlifts.',
        ['Hold one arm straight in front of you and pull the fingers back with your other hand.', 'Then bend the wrist the other way, palm toward you, and pull gently.',
         'Change arms.'],
        ['Bending the elbow.', 'Pulling with force. A light pull is enough.']),
    'clasped-hands-chest': (
        'Opens the chest and the front of the shoulders anywhere, without a wall or a rack.',
        ['Stand tall and clasp your hands behind your back.', 'Draw your shoulders back and down.',
         'Lift your chest and breathe.'],
        ['Lifting your chin instead of your chest.', 'Arching your lower back.']),
    'bench-lat-stretch': (
        'A deep stretch for both lats with your hands on a bench.',
        ['Kneel in front of a bench and put your hands on it, arms long.', 'Sit your hips back.',
         'Let your chest sink between your arms and breathe.'],
        ['Bending your elbows.', 'Moving only the hips and forgetting to let the chest sink.']),
    'rack-upper-back': (
        'Spreads the shoulder blades and lengthens the muscles between them, the ones that rows tighten.',
        ['Hold an upright with both hands at chest height.', 'Sit back with soft knees and let your arms go long.',
         'Round your upper back and let your shoulder blades spread apart.'],
        ['Pulling with bent arms.', 'Keeping the upper back flat.']),
    'standing-side-bend': (
        'One long line from the hip to the fingertips for the obliques.',
        ['Stand with your feet hip width apart and reach one arm up.', 'Lean to the opposite side until you feel it along your ribs.',
         'Keep your hips level and breathe, then change sides.'],
        ['Twisting your chest forward or back.', 'Tipping your hips to lean farther.']),
    'childs-pose': (
        'A resting position that lengthens the lower back and the lats.',
        ['Kneel on the mat and sit your hips back to your heels.', 'Fold forward and reach your arms out in front of you.',
         'Let your head rest and breathe into your back.'],
        ['Lifting your hips off your heels to reach farther.', 'Tensing your shoulders.']),
    'cobra': (
        'Stretches the abs and the front of the trunk after core work.',
        ['Lie on your stomach with your hands on the mat beside your chest.', 'Press up and keep your hips on the mat.',
         'Draw your shoulders away from your ears and breathe.'],
        ['Lifting your hips off the mat.', 'Throwing your head back.']),
    'double-knee-to-chest': (
        'The gentlest way to round a tight lower back, with no weight on it.',
        ['Lie on your back on a mat.', 'Pull both knees toward your chest and hug them.',
         'Keep your head and shoulders relaxed on the mat and breathe.'],
        ['Lifting your head off the mat.', 'Pulling in jerks.']),
    'racked-bar-lat': (
        'A long stretch for both lats with nothing but a bar in the rack.',
        ['Put both hands on a racked bar at about hip height and walk your feet back.', 'Push your hips back until your upper body is about level with the floor.',
         'Let your chest drop between your arms and breathe.'],
        ['Rounding your back.', 'Bending your elbows.']),
    'thread-the-needle': (
        'Turns the upper back and stretches the back of the shoulder.',
        ['Kneel on your hands and knees.', 'Slide one arm under your chest until that shoulder rests on the mat.',
         'Keep your hips over your knees and breathe, then change sides.'],
        ['Putting your weight on your neck.', 'Letting your hips sink back.']),
    'childs-pose-side-reach': (
        'Child’s Pose for one lat at a time.',
        ['Sit back into Child’s Pose with your arms long.', 'Walk both hands to one side.',
         'Keep your hips on your heels, breathe into your ribs, then walk to the other side.'],
        ['Letting your hips slide along with your hands.', 'Holding your breath.']),
    'dead-hang': (
        'Your body weight lengthens the lats, and your grip gets some work too.',
        ['Stand on a step and take the bar, hands about shoulder width apart.', 'Take your feet off the step and let your arms go long.',
         'Keep your shoulders lightly engaged and breathe, then step back down.'],
        ['Jumping up to the bar.', 'Letting your shoulders go completely slack.']),
    'figure-four-glute': (
        'A deep glute stretch that puts no weight on your knees.',
        ['Lie on your back and put one ankle across the other knee.', 'Hold the other thigh and pull it toward your chest.',
         'Keep your head on the mat and breathe, then change sides.'],
        ['Lifting your head and shoulders to reach the leg.', 'Pulling in jerks.']),
    'pigeon-pose': (
        'One of the strongest stretches for the glutes, so ease into it.',
        ['From your hands and knees, bring one shin across the mat in front of you.', 'Slide the other leg long behind you.',
         'Keep your hips level and fold forward from the hips, then change sides.'],
        ['Rolling over onto one hip.', 'Carrying on when your knee hurts.']),
    'ninety-ninety-hip': (
        'Works on the hip while you sit, and you decide how deep it gets.',
        ['Sit with both knees bent 90 degrees, one leg in front of you and one out to the side.', 'Sit tall and make your back long.',
         'Lean over the front shin from the hips, then change sides.'],
        ['Rounding your back to get lower.', 'Lifting the front leg off the mat.']),
    'supine-spinal-twist': (
        'Turns the trunk and stretches the glute while the floor holds you.',
        ['Lie on your back with your arms out to the sides.', 'Bring one knee up and across your body.',
         'Keep both shoulders on the mat and breathe, then change sides.'],
        ['Letting a shoulder come off the mat.', 'Pressing the knee down hard.']),
    'seated-figure-four': (
        'The figure-4 for a gym bench or an office chair.',
        ['Sit on a bench or a firm chair and put one ankle across the other thigh.', 'Sit tall with a straight back.',
         'Lean forward from the hips until you feel it in the glute, then change sides.'],
        ['Rounding your back instead of folding at the hips.', 'Pushing the knee down with force.']),
    'crossed-leg-side-bend': (
        'Stretches the outer hip and the whole side of the body while you stand.',
        ['Stand beside a wall and cross the outer leg behind the other.', 'Push your hips away from the wall.',
         'Reach your outer arm overhead and lean toward the wall, then change sides.'],
        ['Bending forward instead of sideways.', 'Leaning without moving your hips.']),
    'seated-spinal-twist': (
        'A seated turn that reaches the glute and the obliques.',
        ['Sit on the mat with one leg long and put the other foot over it.', 'Sit tall and bring the opposite elbow to the outside of the raised knee.',
         'Turn from your ribs and breathe, then change sides.'],
        ['Slumping before you turn.', 'Yanking yourself around with the arm.']),
    'half-kneeling-hip-flexor': (
        'The first stretch to try when the front of your hip feels tight from sitting.',
        ['Kneel on one knee, on a pad, with the other foot flat in front of you.', 'Tuck your pelvis, squeeze the glute of the back leg and shift forward.',
         'For more, pull the back foot up behind you. Then change sides.'],
        ['Arching your lower back.', 'Leaning your chest forward instead of moving your hips.']),
    'standing-quad-stretch': (
        'The quick quad stretch, with a rack or a wall for balance.',
        ['Hold a rack or a wall with one hand.', 'Bend one knee and hold the foot behind you.',
         'Keep your knees together and push your hips forward, then change legs.'],
        ['Pulling the knee out to the side.', 'Bouncing.']),
    'couch-stretch': (
        'The strongest of our stretches for the hip flexors and quads. Take your time getting into it.',
        ['Kneel in front of a box and put the top of your back foot on it.', 'Put the other foot flat in front of you.',
         'Squeeze the glute of the back leg and rise tall, then change sides.'],
        ['Arching your lower back to get upright.', 'Kneeling on a hard floor without a mat.']),
    'butterfly': (
        'A gentle seated stretch for both inner thighs.',
        ['Sit on the mat and put the soles of your feet together.', 'Hold your feet and sit tall.',
         'Let your knees fall toward the floor by themselves and breathe.'],
        ['Pushing your knees down.', 'Rounding your back.']),
    'frog-stretch': (
        'A deep stretch for both inner thighs that helps in wide squats.',
        ['Kneel on the mat, put your forearms down and move your knees apart.', 'Keep your shins parallel and your back flat.',
         'Ease your hips back until you feel your inner thighs.'],
        ['Dropping into it all at once.', 'Letting your lower back sag.']),
    'side-lunge-stretch': (
        'Stretches one inner thigh at a time, standing, without a mat.',
        ['Stand with your feet wide and your toes forward.', 'Bend one knee and shift to that side. Keep the other leg straight.',
         'Hold with both feet flat, then change sides.'],
        ['Rolling onto the edge of your foot.', 'Turning your toes out.']),
    'deep-squat-hold': (
        'Practices the bottom of the squat and opens the hips and inner thighs there.',
        ['Stand a little wider than your shoulders, toes turned out.', 'Sit down until your hips are below your knees, feet flat.',
         'Put your elbows inside your knees and press them gently outward.'],
        ['Letting your heels lift.', 'Collapsing your chest.']),
    'happy-baby': (
        'Opens the inner thighs and glutes while your back rests on the mat.',
        ['Lie on your back and bring both knees up.', 'Hold your ankles and point your shins straight up.',
         'Ease your knees toward your armpits and breathe.'],
        ['Lifting your head and shoulders.', 'Pulling hard with your arms.']),
    'seated-straddle': (
        'Inner thighs and hamstrings in one seated stretch.',
        ['Sit with your legs wide, kneecaps and toes pointing up.', 'Sit tall with a long back.',
         'Slide your hands forward along the mat and fold from the hips.'],
        ['Letting your knees roll inward.', 'Rounding your back to reach farther.']),
    'supine-hamstring': (
        'The easiest hamstring stretch to do well, because the floor keeps your back flat.',
        ['Lie on your back and put a strap around one foot.', 'Raise that leg, knee long, until you feel the hamstring.',
         'Keep the other leg on the mat and hold, then change legs.'],
        ['Letting the other leg lift.', 'Pulling until your hips roll off the mat.']),
    'seated-hamstring': (
        'Stretches one hamstring at a time, so you notice which side is tighter.',
        ['Sit with one leg long and the other foot against your inner thigh.', 'Make your back long.',
         'Fold forward from the hips over the long leg, then change sides.'],
        ['Rounding your back to touch your toes.', 'Letting the long leg roll outward.']),
    'bench-hamstring': (
        'A standing hamstring stretch for after leg day. All you need is a bench.',
        ['Stand in front of a bench and put one heel on it, toes up.', 'Keep that knee straight and your back flat.',
         'Push your hips back as you lean forward, then change legs.'],
        ['Rounding your back to get lower.', 'Bending the raised knee.']),
    'half-split': (
        'A kneeling stretch for the back of the front leg.',
        ['Kneel on one knee and put the other leg straight out in front of you, heel down, toes up.', 'Keep your hips above the back knee.',
         'Fold forward with a long back, then change sides.'],
        ['Sitting back onto your heel.', 'Rounding your back.']),
    'downward-dog': (
        'Stretches the hamstrings and calves together and opens the shoulders.',
        ['Start on your hands and knees, then lift your hips up and back.', 'Push the floor away with your hands.',
         'Keep your knees soft and let your heels sink toward the floor.'],
        ['Locking your knees and rounding your back.', 'Letting your shoulders sink toward your ears.']),
    'standing-forward-fold': (
        'A relaxed fold for tight hamstrings at the end of a workout.',
        ['Stand with your feet hip width apart and your knees soft.', 'Fold forward from the hips and let your arms hang.',
         'Let your head hang and breathe, then come up slowly.'],
        ['Locking your knees.', 'Bouncing to reach the floor.']),
    'wall-calf': (
        'The standard calf stretch. All you need is a wall.',
        ['Put your hands on a wall and step one foot back.', 'Keep the back heel down and the toes pointing forward.',
         'Lean in until you feel the calf and hold, then change sides.'],
        ['Letting the back heel lift.', 'Turning the back foot out.']),
    'bench-shin': (
        'For the front of the shin, which works in every step you take.',
        ['Sit on the edge of a bench with one foot flat in front of you.', 'Move the other foot back and put the top of its toes on the floor.',
         'Press the ankle down gently until you feel the shin, then change sides.'],
        ['Pressing hard.', 'Putting your full weight on the foot.']),
    'step-calf': (
        'Both calves at once, with more range than on the floor.',
        ['Stand with the front of your feet on a step and your hands on the wall.', 'Keep your knees straight and lower your heels.',
         'Hold and breathe, then rise back up.'],
        ['Bending your knees.', 'Bouncing at the bottom.']),
}
