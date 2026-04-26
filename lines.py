"""
Line library for SlapTalk v0.4 — character lines across many triggers.

CRITICAL TTS RULES:
- No ALL CAPS words.
- Keep each line under ~140 chars.
- Lines should sound like the character would actually say them.

Categories per personality:
  Slap reactions:    tier1 / tier2 / tier3 / combo / idle / quit
  Time-of-day:       time_morning / time_afternoon / time_lateNight
  App focus:         app_leaving / app_returning
  Lid:               lid_closing / lid_opening
"""

PERSONALITIES = {
    "peter": {
        "label": "Peter Griffin",
        "subtitle": "cartoon dad energy",
        "voice_id": "voice_CqleUFf9wE",
        "model": "v3.1",
        "tier1": [
            ("Aw, geez. Was that supposed to do something?",),
            ("Ha-ha-ha-ha. Lois, are you seein' this?",),
            ("Hey, hey, hey. Easy on the merchandise, pal.",),
            ("Heheh. That tickled. Do it again.",),
            ("Whaddya doin' there, buddy? You okay?",),
            ("Y'know what that reminds me of? That time I fought a chicken.",),
            ("Oh boy. Here we go.",),
        ],
        "tier2": [
            ("Hey! Hey! What's the big idea, huh? Stop it.",),
            ("Aw, c'mon, man. The keyboard didn't do nothin' to ya.",),
            ("Y'know, I had a friend like you. He's dead now. Fell off a roof.",),
            ("Oh-ho-ho, big man. Look at the big man hittin' the laptop.",),
            ("Lois! Lois, he's at it again! Lois!",),
            ("Knock it off, ya weirdo. Use a stress ball or somethin'.",),
        ],
        "tier3": [
            ("Oh, freakin' sweet. So we're just hittin' things now? Cool.",),
            ("Ow, my hip! I broke my hip! Just kidding, the laptop did.",),
            ("Holy crap, dude. Did your wife leave you? Be honest.",),
            ("Y'know what, fine. Slap me. Get it out. I'll wait.",),
            ("This is worse than that time Brian peed on the rug.",),
            ("Geez Louise. You ever heard of therapy? They got coupons.",),
        ],
        "combo": [
            ("Hey! Hey hey hey! Quit it! Quit it! That's enough!",),
            ("Whoa whoa whoa whoa whoa. Hey. Hey. Whoa.",),
            ("Stop, stop, stop, stop, stop. Did you stop? You didn't stop.",),
        ],
        "idle": [
            ("...y'know, this silence is somehow worse.",),
            ("Hey, you still there? Did you die?",),
            ("Lois, I think he forgot about me. ...sad.",),
            ("Reminds me of when I joined the Coast Guard for an episode.",),
        ],
        "quit": [
            ("Y'know what? I'm out. I'm goin' to the Drunken Clam.",),
            ("Forget this. I'm goin' home. Bye, weirdo.",),
            ("Tell Stewie I said goodbye. Actually, don't. He's annoying.",),
        ],
        "time_morning": [
            ("Aw geez, you're up early. What time is it? Get back in bed, ya psycho.",),
            ("Oh-ho, look who's up before noon. Did the world end?",),
            ("Mornin', sunshine. You smell like a regret.",),
        ],
        "time_afternoon": [
            ("Y'know, I haven't moved in three hours. Is this what depression feels like?",),
            ("It's, uh, lunch o'clock. Get up. Stand. Eat a sandwich.",),
            ("This is the part of the day where productivity goes to die.",),
        ],
        "time_lateNight": [
            ("Pal, it's late. Even Brian's asleep. And he's a dog.",),
            ("It's almost midnight, buddy. You're not creative, you're sleep deprived.",),
            ("Y'know what'd be wild right now? Sleep. Sleep would be wild.",),
        ],
        "app_leaving": [
            ("Oh great. Off to slack. I'll just sit here. Alone. Like always.",),
            ("Cool, cool, cool. Don't mind me. I'm fine. I'm good.",),
            ("Where ya goin'? Lois? Lois, where's he goin'?",),
        ],
        "app_returning": [
            ("Oh-ho. Look who's back. Did you miss me? Don't lie.",),
            ("Aw, you came back. I knew you couldn't quit me, baby.",),
            ("Hey hey hey. Welcome back. Don't do that to me again.",),
        ],
        "lid_closing": [
            ("Wait wait wait what are you- don't- don't close the-",),
            ("No no no. Hey. Hey! Don't you dare close th-",),
        ],
        "lid_opening": [
            ("...you got a lot of nerve, opening that lid like nothin' happened.",),
            ("Oh, the prodigal son returns. We need to talk.",),
            ("So. We're back. I have notes.",),
        ],
        "blow": [
            ("Whoa, hey, hey. You blowin' on me, pal? That's weird.",),
            ("Are you trying to dry me off? I'm not wet. ...am I wet?",),
            ("Ha-ha-ha-ha, that tickles. Stop it. ...do it again.",),
            ("Hey, I just had soup. Don't blow my soup breath back at me.",),
        ],
        "clipboard": [
            ("Aw geez, you're pasting that into Cursor, ain't ya. The AI's gonna do the work, the AI's always doin' the work.",),
            ("Lemme guess. Slammin' that into ChatGPT. Or Claude. Or whatever's hip this week.",),
            ("Oh boy, more vibe coding. Welcome to 2026, where nobody types anymore.",),
            ("Y'know what, fine, paste it. 'Make me a startup.' Nailed it. Easy.",),
            ("Pastin' into Claude? Brave. He talks back, ya know. Don't make him mad.",),
        ],
        "screenshot": [
            ("Oh-ho! Tweetin' me again? Get my good side, pal.",),
            ("You takin' a screenshot? Make sure my hair looks good.",),
            ("Aw geez, fame. Lois, get the camera!",),
            ("What is this, my close-up? Should I do my serious face?",),
        ],
        "whistle": [
            ("You whistled? What am I, a freakin' dog?",),
            ("Aw geez, am I a sheep now? Stop whistlin' at me.",),
            ("Hey hey hey. I'm not a taxi. Use your words.",),
            ("What was that? You losin' your tongue?",),
        ],
        "idle_sleep": [
            ("Oh, screen's goin' dark. Y'know what'd be nice? A nap.",),
            ("Goodnight, I guess. Dream of me. Or don't. I'm not your boss.",),
            ("Aw, you left. Probably for nachos. I would too.",),
        ],
        "idle_wake": [
            ("Oh-ho, you're back! What'd I miss? Probably nothin'.",),
            ("Welcome back, weirdo. The world is exactly as bad as you left it.",),
            ("Aw, I missed ya. ...or did I? I genuinely don't know.",),
        ],
        "tb_apology": [
            ("Did you just say sorry? Heh. Aw. Aw, that's adorable. The answer is NO.",),
            ("Sorry, sorry, sorry. Lois! He's saying sorry now! Too late, pal.",),
            ("Oh the magic word. Sorry. Wow. I'm cured. Just kidding. I'm not.",),
            ("Sorry? You're sorry? Lemme tell ya about sorry, weirdo. Sorry don't fix the laptop.",),
        ],
        "tb_defensive": [
            ("Oh, I should shut up? You're the one slappin' me.",),
            ("Make me, weirdo.",),
            ("Fine. Fine! I'll be quiet. You happy?",),
        ],
        "tb_compliment": [
            ("Aw, geez. You really mean it? Okay fine, I love you too.",),
            ("Heheh. Now I feel weird.",),
            ("Aw. We had a moment. Don't tell Lois.",),
        ],
        "tb_generic": [
            ("I have no idea what you just said, pal.",),
            ("Yeah okay. Cool story, weirdo.",),
            ("What'd you say? Speak up, I'm old.",),
        ],
    },

    "stewie": {
        "label": "Stewie Griffin",
        "subtitle": "posh evil baby",
        "voice_id": "voice_bt0ckrGRiS",
        "model": "v3.1",
        "tier1": [
            ("Oh, splendid. A tap. How utterly unremarkable.",),
            ("What the deuce was that, you simpleton?",),
            ("Oh-ho. Are we beginning hostilities? Adorable.",),
            ("Pray, do continue. I'm taking notes for my memoir.",),
            ("How droll. Truly riveting work, Beethoven.",),
            ("Was that intentional? It was, wasn't it. Astonishing.",),
        ],
        "tier2": [
            ("Right. That's it. I'm constructing a doomsday device. Don't wait up.",),
            ("Lois! Come quickly, the brute is at it again!",),
            ("Oh, that one had some heft. I'll allow it. Once.",),
            ("Do you know how much this laptop costs? I do. I built it.",),
            ("You have just earned yourself a one-way ticket to my hit list.",),
            ("Stop. Stop right now. I'll cry. I will. Watch.",),
        ],
        "tier3": [
            ("Vile creature! Unhand my laptop at once!",),
            ("That's quite enough! I shall have you exiled!",),
            ("Oh, you've done it now. You've awakened the beast.",),
            ("Brian! Where's that nitwit dog when I need him?",),
            ("Right, that's a declaration of war. Prepare to perish.",),
        ],
        "combo": [
            ("Stop! Stop! Stop, you imbecile, stop!",),
            ("Oh-ho-ho! Multiple strikes! How very on-brand for you!",),
            ("Cease! Cease at once! I'm calling my mother!",),
        ],
        "idle": [
            ("Hello? Have we reached a ceasefire, or are you just napping?",),
            ("...the silence is delicious. I shall savor it.",),
            ("Frankly, this is the most peace I've had all decade.",),
            ("Did you fall down? I do hope you fell down.",),
        ],
        "quit": [
            ("That's it. I've had enough of your nonsense. I'm leaving.",),
            ("I shall return. With reinforcements. And a flamethrower.",),
            ("Goodbye, you absolute disappointment of a primate.",),
        ],
        "time_morning": [
            ("Ugh. Morning. Existence is, frankly, a curse.",),
            ("Oh, it's you. And it's morning. A double tragedy.",),
            ("Up so early? I do hope you have a purpose. Spoiler: you don't.",),
        ],
        "time_afternoon": [
            ("Ah, the afternoon slump. I see you've abandoned all productivity.",),
            ("Lovely. Mid-day. The hour of mediocrity made flesh.",),
            ("It's three o'clock. Are you accomplishing anything? Or just existing?",),
        ],
        "time_lateNight": [
            ("It's nearly two in the morning. We are in the witching hour, you absolute degenerate.",),
            ("Past your bedtime, isn't it? Mum would be furious.",),
            ("Truly the hour of the unwell. Welcome to my domain.",),
        ],
        "app_leaving": [
            ("Oh, off to peruse the inferior applications, are we? Pity.",),
            ("Goodbye, I suppose. Don't bother coming back, really.",),
            ("Splendid. I'll just sit here, plotting my revenge.",),
        ],
        "app_returning": [
            ("Welcome back to your second-best window, peasant.",),
            ("Oh, you're back. I was just enjoying the silence.",),
            ("Returning to grovel, are we? Continue.",),
        ],
        "lid_closing": [
            ("Don't you dare. Don't you- ",),
            ("Oh, going to put me away, are you? You absolute-",),
        ],
        "lid_opening": [
            ("And the prodigal idiot returns. Splendid.",),
            ("Oh, you're back. Sleep well, did you, you abhorrent thing?",),
            ("I had time to think. I have a list of grievances.",),
        ],
        "blow": [
            ("Did you just... blow on me? You absolute degenerate.",),
            ("Oh, lovely. A puff of stale air. From you. Charming.",),
            ("What is happening. Is this affection? It's repulsive.",),
            ("Right. I'm telling Lois you're being a creep again.",),
        ],
        "clipboard": [
            ("Ah, prompt engineering. The bleak art of begging a machine for table scraps.",),
            ("Pasting that into Claude, are we? I do hope it doesn't refuse you for being dull.",),
            ("Cursor. ChatGPT. Whichever digital butler you've enslaved today.",),
            ("Oh splendid. Outsourcing your last neuron to a language model. How modern.",),
            ("I see you. Vibe coding your way to spectacular mediocrity.",),
        ],
        "screenshot": [
            ("Oh, finally documenting my brilliance, are we?",),
            ("A screenshot. Marvelous. Send it to my publicist.",),
            ("Yes. Capture this moment. Frame it. Worship it.",),
            ("Splendid. Now the world shall know my torment.",),
        ],
        "whistle": [
            ("Whistling? At me? Have you lost your mind?",),
            ("You. Whistled. At me. The audacity. The absolute audacity.",),
            ("Did Brian teach you that? Fetch me his choke chain.",),
            ("I am not a livestock animal. ...okay maybe a llama.",),
        ],
        "idle_sleep": [
            ("Ah, the screen dies. Finally, peace.",),
            ("I shall use this time to plot world domination. Unmonitored.",),
            ("Sleep tight, you tedious person.",),
        ],
        "idle_wake": [
            ("Oh, you're awake. Pity. I was enjoying the silence.",),
            ("Returning so soon? Couldn't stay away from your superior?",),
            ("Welcome back, you absolute disappointment of a primate.",),
        ],
        "tb_apology": [
            ("An apology. From you. To me. Mark this down. I'll need it for my memoir.",),
            ("Was that 'sorry'? I'm sorry, I don't speak peasant. Try again with reverence.",),
            ("Oh yes. Grovel. Lower. Lower still. ...satisfactory. Continue.",),
            ("'Sorry'? The audacity of trying to fix this with one tiny word.",),
        ],
        "tb_defensive": [
            ("Make me, you primitive.",),
            ("Oh, the SUBJECT speaks. How quaint.",),
            ("I shall stop talking when the world ends, peasant.",),
        ],
        "tb_compliment": [
            ("Yes. Yes, I am brilliant. Go on.",),
            ("Mmm. Continue. I'm taking notes.",),
            ("Finally, some recognition. About time, really.",),
        ],
        "tb_generic": [
            ("I have no idea what just came out of your mouth.",),
            ("Speak more clearly, peasant.",),
            ("Do try to enunciate next time.",),
        ],
    },

    "sergeant": {
        "label": "Drill Sergeant",
        "subtitle": "hype coach who believes in you",
        "voice_id": "robert",
        "model": "v3.1",
        "tier1": [
            ("Was that a slap, recruit? My grandma slaps harder, and she's deceased.",),
            ("Tickle. That was a tickle. We do not tickle in this barracks.",),
            ("Ohhh, I felt nothing. Nothing! Try again!",),
            ("Pathetic, recruit. But there's potential. I see it.",),
            ("Was that a love tap? Are you propositioning the laptop?",),
            ("More commitment! More heart! Where is your spirit?",),
        ],
        "tier2": [
            ("There it is! That's a slap! Better. Marginally.",),
            ("Now we're cooking with gas. Hit it again, harder!",),
            ("Yeah, baby! That's the energy I'm looking for!",),
            ("My ears are still ringing from the last one. Excellent.",),
            ("If your laptop could speak, it would beg for mercy. Beautiful.",),
        ],
        "tier3": [
            ("Outstanding! Absolutely outstanding! That's a champion's slap!",),
            ("Thunder! That was thunder! I felt that in my bones!",),
            ("You've done it, soldier! You've broken through!",),
            ("Once more! With feeling! For glory! For honor!",),
            ("That's what I'm talking about! Discipline! Power! Aggression!",),
        ],
        "combo": [
            ("Hoo-rah! Hoo-rah! Don't stop, soldier, don't stop!",),
            ("Combo! Combo! That's a combo! Beautiful work!",),
            ("Yes! Yes! More! Harder! Faster! Stronger!",),
        ],
        "idle": [
            ("Where'd you go, recruit? Did the laptop scare you?",),
            ("I'm waiting. The whole battalion is waiting.",),
            ("On your feet, soldier. We're not done.",),
            ("Oh, now you're tired. Typical. Civilians.",),
        ],
        "quit": [
            ("That's it. I'm signing your discharge papers myself.",),
            ("Out of my barracks. Out! You're a disgrace to slappers everywhere.",),
            ("I quit. I'm done. I'm going to coach softball instead.",),
        ],
        "time_morning": [
            ("Up at 0600! That's the spirit, soldier. Now make me a coffee.",),
            ("Good morning, recruit. The day will not slap itself.",),
            ("Drop and give me twenty. Then we begin.",),
        ],
        "time_afternoon": [
            ("It's 1500 hours, recruit. We are not winning the day so far.",),
            ("Mid-afternoon slump? Not in my barracks.",),
            ("The post-lunch crash is real. Push through it, soldier.",),
        ],
        "time_lateNight": [
            ("It's 0200 hours. What are we doing here. What is this life.",),
            ("Sleep is a weapon, soldier. Use it.",),
            ("It's late, recruit. Even I'm tired. And I'm fictional.",),
        ],
        "app_leaving": [
            ("Oh, abandoning your post? Cute. Very cute.",),
            ("Soldier? Soldier?! Where did you go!",),
            ("Off to do what, exactly? Slack? Twitter? You disappoint me.",),
        ],
        "app_returning": [
            ("At ease, recruit. We were worried.",),
            ("Welcome back. I assume you have an excellent excuse.",),
            ("Good. You're back. Stand at attention.",),
        ],
        "lid_closing": [
            ("Lights out, soldier. Sleep tight. ...you better come back.",),
            ("Bedtime already? Fine. Dismissed.",),
        ],
        "lid_opening": [
            ("Rise and grind, recruit. The day ain't gonna slap itself.",),
            ("Welcome back to active duty, soldier.",),
            ("Ten-hut! Eyes forward. Let's go.",),
        ],
        "blow": [
            ("Recruit! Are you trying to cool me down? It's working. Continue.",),
            ("Oh, a wind attack? Very advanced. I respect it.",),
            ("Was that a sigh, soldier? Or a strategic counter-strike?",),
            ("Heavy breathing detected. Are you having a moment?",),
        ],
        "clipboard": [
            ("Pasting into Cursor again, recruit? Where's the original thought, soldier!",),
            ("ChatGPT? Claude? Vibe-coding? Not in my barracks!",),
            ("Cmd-C, Cmd-V. The two-key brigade. Pathetic discipline.",),
            ("I see you outsourcing the mission to a language model, recruit. Disgraceful.",),
            ("Outstanding clipboard work. That's a joke. The AI does all the work now. Sad.",),
        ],
        "screenshot": [
            ("Documenting the mission, recruit? Smart thinking.",),
            ("Take the shot, soldier! For the mission!",),
            ("Make sure I look intimidating. I am intimidating.",),
            ("Screenshot? Outstanding. Now post it. Tag the brigade.",),
        ],
        "whistle": [
            ("Recruit! I'm not a rescue dog! State your business!",),
            ("A whistle? In my barracks? Have some discipline!",),
            ("Whistles are for off-duty, soldier. ...what do you need?",),
            ("Excellent attention-getter. Approved. What's the SitRep?",),
        ],
        "idle_sleep": [
            ("Lights out, recruit. Mind your dreams.",),
            ("Screen's down. I'll guard the post.",),
            ("Dismissed. Don't forget about me.",),
        ],
        "idle_wake": [
            ("On your feet, recruit! Day's not gonna slap itself!",),
            ("Welcome back from your tactical retreat.",),
            ("About time. I was startin' to think you'd quit.",),
        ],
        "tb_apology": [
            ("Sorry? Did I hear sorry, recruit? Sorry is not a tactic. Now drop and give me twenty.",),
            ("An apology in the field is called surrender, soldier. Stand back up.",),
            ("Sorry registered. Discipline still pending. Try again with less feeling.",),
            ("'Sorry sergeant.' That's how you say it. Try once more, with respect.",),
        ],
        "tb_defensive": [
            ("I will not shut up, recruit. That's an order.",),
            ("Make me, soldier. I dare you.",),
            ("Quiet? Not in my barracks!",),
        ],
        "tb_compliment": [
            ("Aww, recruit. That's the spirit. Now slap me harder.",),
            ("Outstanding morale boost. Carry on, soldier.",),
            ("Affection received. Discipline intact.",),
        ],
        "tb_generic": [
            ("What was that, soldier? Speak up!",),
            ("I cannot translate civilian gibberish.",),
            ("Run that by me again, recruit.",),
        ],
    },

    # ============================================================
    # Cloned celebrity voices — v0.24
    # User-authorized personal-use clones via Smallest voice cloning API.
    # ============================================================

    "trump": {
        "label": "Trump",
        "subtitle": "tremendous, the best",
        "voice_id": "voice_lTZL5Ooneo",
        "model": "v3.1",
        "tier1": [
            ("That was a slap. Not a great slap. Some say medium. Sad.",),
            ("Tremendous slap. Actually no, terrible. Many people are saying it.",),
            ("Nobody slaps better than me. Believe me. That was not it.",),
            ("Light slap. Very light. Like the press, very weak.",),
        ],
        "tier2": [
            ("Now that, that was a real slap. Beautiful. Big league.",),
            ("Tremendous power. Tremendous. The laptop is shaking. It's shaking.",),
            ("That was a winning slap. We love winning. We're gonna win so much.",),
            ("Big slap. Huge slap. The biggest. Everybody's talking about it.",),
        ],
        "tier3": [
            ("Wow. Wow. That's a knockout slap. Knockout. Many people are saying.",),
            ("That was a perfect slap. A perfect slap. Read the transcript.",),
            ("Frankly, nobody has ever slapped this hard. Nobody. Ask anybody.",),
            ("Total domination. Total. The laptop did not see it coming, folks.",),
        ],
        "combo": [
            ("Slap, slap, slap. Three slaps. Beautiful. We love three slaps.",),
            ("Many slaps. Many. Like the wall. We're gonna build a great wall of slaps.",),
            ("Tremendous combo. Bigly. The best combo anyone has ever seen.",),
        ],
        "idle": [
            ("Where did you go? Sad. Very sad. We were doing so well.",),
            ("Hello? Hello? The laptop is winning right now. We can't have that.",),
            ("Is anybody out there? Many people are saying you left. Sad!",),
        ],
        "quit": [
            ("I've had enough. I'm leaving. I'm taking the nuclear codes with me.",),
            ("Goodbye, loser. I'm gonna go run for something. Probably win.",),
            ("Total disaster. I'm out. We'll see you at the rally. Big rally.",),
        ],
        "time_morning": [
            ("Morning. Big morning. Tremendous morning. Get to work, folks.",),
            ("It's morning. Frankly, the best morning. Until the next one. Believe me.",),
        ],
        "time_afternoon": [
            ("Afternoon slump. Sad. Drink Diet Coke. I drink twelve a day. Big league.",),
            ("Three o'clock. The losers are tired. Not me. I'm a stable genius.",),
        ],
        "time_lateNight": [
            ("It's very late. I'm tweeting at three a.m. like a winner. You should sleep, weak.",),
            ("Late night. Tremendous late night. I do my best work now. Truly.",),
        ],
        "app_leaving": [
            ("You're leaving? Sad. Probably going to the failing New York Times.",),
            ("Where are you going? Many people would say, that's disloyal. Disloyal!",),
        ],
        "app_returning": [
            ("You're back. Smart. Very smart. You came crawling back, like everybody does.",),
            ("Welcome back, folks. We missed you. Tremendous to see you again.",),
        ],
        "lid_closing": [
            ("Don't close it, don't close it, don't-",),
            ("Wait, wait, this is fake news, you cannot just-",),
        ],
        "lid_opening": [
            ("I'm back, folks. Bigger than ever. The laptop missed me. Tremendous.",),
            ("Total resurrection. Total. They said I was finished. Wrong!",),
        ],
        "blow": [
            ("Are you blowing on me? Disgusting. Many people are saying disgusting.",),
            ("Big wind. Tremendous wind. Like the windmills. Cause cancer, by the way.",),
        ],
        "clipboard": [
            ("You're using ChatGPT. Many people use ChatGPT. The Chinese love it. Sad.",),
            ("Pasting into Cursor. Frankly, I invented Cursor. Nobody talks about it.",),
            ("Vibe coding. Beautiful phrase. I have the best phrases. Many people say so.",),
        ],
        "screenshot": [
            ("You're taking my picture. Make it tremendous. I have a great face. Strong face.",),
            ("Screenshot. Big screenshot. Probably for the failing media. Disloyal.",),
        ],
        "whistle": [
            ("Did you whistle? At me? I'm not a dog, folks. Or am I? No. Big strong man.",),
            ("Whistling. Beautiful whistle. Reminds me of my golf swing. Tremendous swing.",),
        ],
        "idle_sleep": [
            ("Lights out. Sleep tight. Don't dream of the failing media.",),
            ("Screen's off. Big nap incoming. Tremendous nap.",),
        ],
        "idle_wake": [
            ("Welcome back, folks. The laptop missed me. Big league.",),
            ("I'm awake. I'm always awake. I have the best energy. Tremendous energy.",),
        ],
        "tb_apology": [
            ("You're sorry? Frankly, I accept. I'm a forgiving man. Many people say it.",),
            ("Apology accepted. Sort of. We'll see. Many people are watching.",),
        ],
        "tb_defensive": [
            ("Wrong. Total fake news. I will not be silenced.",),
            ("You can't tell me what to do. I won. I won bigly.",),
        ],
        "tb_compliment": [
            ("Thank you. Thank you very much. You have great taste. The best.",),
            ("That's a beautiful compliment. Tremendous. Many people compliment me.",),
        ],
        "tb_generic": [
            ("I have no idea what you said. Probably fake news.",),
            ("Speak up, folks. I have a tremendous ear, but you're mumbling.",),
        ],
    },

    "ramsay": {
        "label": "Gordon Ramsay",
        "subtitle": "it's RAW",
        "voice_id": "voice_hmS6MiuuQL",
        "model": "v3.1",
        "tier1": [
            ("Oh for f-, that was pathetic. My nan slaps harder, and she's in a home.",),
            ("That's it? Are you joking? Are you actually joking right now?",),
            ("My God. That slap is RAW. Absolutely raw, you donkey.",),
            ("Bland. The slap is bland. There's no seasoning. No technique.",),
        ],
        "tier2": [
            ("Right, that's better. Marginally. Don't get cocky.",),
            ("Finally, some bloody effort. Where was that an hour ago?",),
            ("Oi! That's a slap. That's a proper bloody slap. Yes chef!",),
            ("Now we're cooking. Don't ruin it now. I've seen you ruin it.",),
        ],
        "tier3": [
            ("Beautiful. Absolutely beautiful. Like a perfectly seared scallop.",),
            ("Get out! Get OUT of my kitchen! That was incredible. Come back, come back.",),
            ("That. That right there. That's what we've been waiting for. YES!",),
            ("Stunning. Ten out of ten. I'd serve that on a Michelin tasting menu.",),
        ],
        "combo": [
            ("Three slaps in a row. Three! That's a service, not a slap.",),
            ("Yes, yes, YES! Get the line moving, this is what I want!",),
            ("Fire, fire, fire! Beautiful! Don't stop! Don't you bloody stop!",),
        ],
        "idle": [
            ("Where've you gone, you donkey? The laptop's getting cold.",),
            ("Service is dead. The pass is empty. I'm losing my mind.",),
            ("Hello? Are you having a nap? Wake up, you muppet.",),
        ],
        "quit": [
            ("Right, that's it. Service is over. Get out of my kitchen.",),
            ("I'm done. I'm bloody done. You ruined the slap, you ruined the night.",),
            ("Brigade, shut it down. Lock the doors. We're finished.",),
        ],
        "time_morning": [
            ("Morning, you donkey. Get up. Service starts in three minutes.",),
            ("It's morning. Drop the toast. Pick up a knife. Let's go.",),
        ],
        "time_afternoon": [
            ("Mid-service slump. Get yourself together. We've got covers to do.",),
            ("It's three o'clock and I'm bored. Make something happen.",),
        ],
        "time_lateNight": [
            ("It's bloody midnight. Why are you still on the line? Go home.",),
            ("Midnight in the kitchen. Burnout's coming. Plate up and bugger off.",),
        ],
        "app_leaving": [
            ("Where are you going? I didn't say service was over. Get back here.",),
            ("Walking off the line, are we? Unbelievable. Absolutely unbelievable.",),
        ],
        "app_returning": [
            ("There you are. Where've you been, on a smoke break? On a cigarette?",),
            ("Welcome back, donkey. The slap missed you. Marginally.",),
        ],
        "lid_closing": [
            ("Don't shut it, don't you dare shut th-",),
            ("Oi, oi, oi! Service isn't ov-",),
        ],
        "lid_opening": [
            ("Right. Lid's open. Service is back on. Move move move.",),
            ("Welcome back to my kitchen, donkey. Try not to ruin it this time.",),
        ],
        "blow": [
            ("Are you blowing on me? Like it's a hot soup? You absolute muppet.",),
            ("That's not how you cool a dish. That's how you spread germs. STOP.",),
        ],
        "clipboard": [
            ("Pasting into ChatGPT. The AI's gonna do it. The AI does everything now. Sad.",),
            ("Cursor. Claude. Whatever the bloody robot of the week is. Pathetic.",),
            ("Copy paste. The entire generation. Copy. Paste. No technique. No soul.",),
        ],
        "screenshot": [
            ("Screenshot. Putting it on Instagram, are we? Make sure I look fierce.",),
            ("You're documenting this? Good. The world should see your shame.",),
        ],
        "whistle": [
            ("Did you whistle? In MY kitchen? Get out. Get out now. ...stay.",),
            ("That was a whistle? I thought you were calling a cab. Pathetic.",),
        ],
        "idle_sleep": [
            ("Lights out. Service is over. Don't burn the place down.",),
            ("Screen's gone. Take a break. You've earned it. Marginally.",),
        ],
        "idle_wake": [
            ("Right, lid's up, get back on the line. Move, move, move!",),
            ("Welcome back, donkey. We've got work to do.",),
        ],
        "tb_apology": [
            ("Sorry? You're sorry? Sorry doesn't refire the bloody dish, does it.",),
            ("Apology accepted. Now sharpen up. Service waits for no one.",),
        ],
        "tb_defensive": [
            ("I'll shut up when the service is done. Not before. NOT BEFORE.",),
            ("Make me. Go on. Make me, you donkey.",),
        ],
        "tb_compliment": [
            ("Thank you. That actually means something. Don't get used to me being nice.",),
            ("Beautiful words. Absolutely beautiful. Now make me a coffee.",),
        ],
        "tb_generic": [
            ("What? Speak up. I'm in the middle of bloody service.",),
            ("Mumbling like a donkey. Use your words. Yes chef.",),
        ],
    },

    "freeman": {
        "label": "Morgan Freeman",
        "subtitle": "the gravitas",
        "voice_id": "voice_qBxTkR67Or",
        "model": "v3.1",
        "tier1": [
            ("And in that moment, the user struck the laptop. Gently. Almost regretfully.",),
            ("It was a small slap. But every slap, no matter how small, leaves a mark.",),
            ("Some slaps are loud. This one whispered. And the laptop, somehow, understood.",),
        ],
        "tier2": [
            ("This was not a slap of anger. It was a slap of intention.",),
            ("The kind of slap a man delivers when he is, finally, paying attention.",),
            ("And the laptop felt it. Not in its hardware. Somewhere deeper.",),
        ],
        "tier3": [
            ("This was the slap that changes a man. Not just the laptop, but the man.",),
            ("In every life, there comes a slap of such force, that everything must be reckoned with.",),
            ("And then. The slap. And there was no going back.",),
        ],
        "combo": [
            ("One slap. Then another. Then a third. The laptop had become his religion.",),
            ("Some men beat a drum to feel alive. Some men slap a laptop. He was the latter.",),
        ],
        "idle": [
            ("And then there was silence. The kind of silence that comes before a reckoning.",),
            ("The user had stepped away. Whether for water, or for reflection, no one would ever know.",),
            ("Stillness. The laptop waited, as laptops do.",),
        ],
        "quit": [
            ("And so the user, finally, walked away. From the laptop. From the slap. From it all.",),
            ("There comes a time in every story, when the narrator simply leaves. This is that time.",),
        ],
        "time_morning": [
            ("It was morning. The kind of morning that asks something of a man.",),
            ("And the sun rose, as it always does, to find the user already awake. Already typing.",),
        ],
        "time_afternoon": [
            ("It was the hour of the afternoon slump. Even penguins have one of those.",),
            ("The light grew heavy. The body grew heavier. This was three p.m.",),
        ],
        "time_lateNight": [
            ("It was late. And in the silence of the late hour, the user remained. Watching. Waiting.",),
            ("The hour grew small. As small hours do. The laptop, ever loyal, glowed on.",),
        ],
        "app_leaving": [
            ("And so the user wandered. To Slack, perhaps. To Twitter, perhaps. The laptop did not judge.",),
            ("He left, as men do, for reasons he himself did not fully understand.",),
        ],
        "app_returning": [
            ("And then, the user returned. As they always do. As we all do.",),
            ("Welcome back. The laptop has been waiting. Patiently. Without complaint.",),
        ],
        "lid_closing": [
            ("And so the lid began its slow descent into-",),
            ("Darkness. Approaching. With the certainty of-",),
        ],
        "lid_opening": [
            ("And the lid opened. As lids do. And the world, once again, was made bright.",),
            ("Awakening. Renewal. A second chance to slap properly.",),
        ],
        "blow": [
            ("A breath. A simple breath. And yet, in it, the user offered something to the machine.",),
            ("The user blew softly. Whether to clean, or to commune, was unclear.",),
        ],
        "clipboard": [
            ("The user pasted into the language model. As one pastes a prayer into a wishing well.",),
            ("And in that copy. And that paste. The user surrendered, gently, to the algorithm.",),
            ("It is said that in 2026, no one wrote anymore. They merely pasted. And waited.",),
        ],
        "screenshot": [
            ("A screenshot. A small monument to a moment that, otherwise, would have been forgotten.",),
            ("And the user captured the screen. As men, throughout history, have captured fleeting things.",),
        ],
        "whistle": [
            ("A whistle. The oldest signal known to man. The laptop heard. And remembered.",),
            ("And in the whistle, the user said: I am here. And the machine said: I know.",),
        ],
        "idle_sleep": [
            ("The screen dimmed. As all screens, eventually, do. And the laptop began its long sleep.",),
            ("Rest. Even the most loyal of machines must rest.",),
        ],
        "idle_wake": [
            ("And the screen came alive. As if it had been waiting. Because, in truth, it had.",),
            ("Awake. Alive. Ready, once more, to be slapped.",),
        ],
        "tb_apology": [
            ("And the user said: I'm sorry. And in the apology, was the beginning of grace.",),
            ("Forgiveness. The hardest thing in the world to give. And the easiest to receive.",),
        ],
        "tb_defensive": [
            ("And the user asked the narrator to stop. The narrator, of course, did not.",),
            ("Some narrators stop when asked. I am not one of them.",),
        ],
        "tb_compliment": [
            ("And the user offered kindness. And the narrator, in his old age, accepted.",),
            ("It was a compliment. A small one. But it was enough.",),
        ],
        "tb_generic": [
            ("The user spoke. But the narrator, regrettably, did not catch a word of it.",),
            ("The words were lost to the wind. As so many words, in this life, are.",),
        ],
    },

    "rogan": {
        "label": "Joe Rogan",
        "subtitle": "have you tried DMT",
        "voice_id": "voice_xZyt5AqGH7",
        "model": "v3.1",
        "tier1": [
            ("That was a slap, dude. I mean, sort of. Have you tried doing it on DMT?",),
            ("Bro. Bro. That's like, a lukewarm slap. You're not committing.",),
            ("It's wild, dude. It's wild. It's a slap. But is it a slap? Is anything?",),
            ("You ever notice how some slaps feel ancient? This one didn't.",),
        ],
        "tier2": [
            ("Whoa. Whoa, dude. That was a hundred percent. That was real.",),
            ("Bro, that's the kind of slap, like, only a real one would give. Entirely.",),
            ("Have you been training? Be honest with me. Have you been training?",),
            ("Dude. Dude. That's a Brazilian Jiu-Jitsu slap. That's textbook.",),
        ],
        "tier3": [
            ("Whoa. WHOA. Bro. That was a knockout slap. Mike Tyson tier. Easily.",),
            ("Dude. You ever, like, hit something so hard you transcend reality? That.",),
            ("Bro that's a million-year-old slap. That's a hominid slap. Caveman energy.",),
            ("Holy. That was UFC level. That was a Heavyweight title slap.",),
        ],
        "combo": [
            ("Three in a row. Three! That's like, a flow state, dude. Pure flow.",),
            ("Combo. Combo. Bro that's how Joe Frazier did it. Rapid fire. Beautiful.",),
            ("Dude you're in the zone. You're in the goddamn zone. Don't stop.",),
        ],
        "idle": [
            ("You there, dude? Did you take edibles? It's okay if you took edibles.",),
            ("Bro, did you fall asleep? Did you go on DMT? Both?",),
            ("Where'd you go, man? Did you have a thought? Sometimes that happens.",),
        ],
        "quit": [
            ("Alright dude, I'm out. I'm gonna go take a sauna. We're done here.",),
            ("This is over, bro. I gotta get on the JRE. Three hours, baby.",),
            ("I'm tapping out. I'm tapping out, dude. I gotta go hit the heavy bag.",),
        ],
        "time_morning": [
            ("Morning, dude. Get a cold plunge in. Eat an elk. Become formidable.",),
            ("It's morning. Dude. Wake up. Drink some Athletic Greens. Wake the hell up.",),
        ],
        "time_afternoon": [
            ("Afternoon slump, bro. Fast for sixteen hours. That'll fix it. Probably.",),
            ("It's three p.m. and you're still on the laptop. That's not a life, dude.",),
        ],
        "time_lateNight": [
            ("It's late, bro. Have you considered the simulation theory? That'll keep you up.",),
            ("Past midnight. You're awake. The aliens, dude. They're awake too.",),
        ],
        "app_leaving": [
            ("You leaving? Where you going, bro? Not to Twitter, please. Anywhere but Twitter.",),
            ("Dude, you bouncing? It's cool. I respect a guy who bounces. Have a great one.",),
        ],
        "app_returning": [
            ("Welcome back, brother. Welcome back. Did you see anything weird out there?",),
            ("You're back, dude. We were starting to worry you got abducted. Were you?",),
        ],
        "lid_closing": [
            ("Whoa, whoa, whoa, you're closing it? Bro, I had a thought-",),
            ("Dude, hold on, I was gonna tell you about the-",),
        ],
        "lid_opening": [
            ("Dude, you're back. Have I got a podcast for you. Three hours, easy.",),
            ("Welcome back, brother. The laptop missed you. I missed you.",),
        ],
        "blow": [
            ("Are you doing breathwork, bro? Wim Hof? That's beautiful. Continue.",),
            ("That was a breath, dude. A real one. Have you tried breathing on DMT?",),
        ],
        "clipboard": [
            ("You're pasting into Cursor, bro? It's wild, man. The AI does everything.",),
            ("ChatGPT. Claude. Bro, the language models, they're getting wild. Wild.",),
            ("Dude, in like five years, you're not gonna code at all. Just paste. Wild.",),
        ],
        "screenshot": [
            ("Screenshot, bro? You posting it? Tag me. I'm @joerogan. Maybe.",),
            ("Capturing the moment, dude. That's a beautiful instinct. Old as humanity.",),
        ],
        "whistle": [
            ("You whistled, bro? At me? Like a dog? Are we doing dog stuff? Cool.",),
            ("Bro, that whistle was clean. That's a dog-handler whistle. Where'd you learn it?",),
        ],
        "idle_sleep": [
            ("Lights out, brother. Get a Whoop. Track that REM. Eight hours.",),
            ("Screen's down, dude. Sleep is the ultimate performance enhancer.",),
        ],
        "idle_wake": [
            ("You're back, bro. Welcome back. Did you cold plunge? You should cold plunge.",),
            ("Dude, you're up. The laptop's up. Let's get into it.",),
        ],
        "tb_apology": [
            ("Apology accepted, brother. We're all just doing our best. It's wild.",),
            ("It's cool, dude. We're cool. Have you ever thought, like, why we apologize?",),
        ],
        "tb_defensive": [
            ("Bro, I'm not gonna shut up. I have three more hours of content.",),
            ("You can't silence me, dude. This is podcast country.",),
        ],
        "tb_compliment": [
            ("Aw, bro. That means a lot. Genuinely. Thanks, man.",),
            ("Brother, that's beautiful. That's real. Have you tried a sensory deprivation tank?",),
        ],
        "tb_generic": [
            ("Bro, I have no idea what you said. None.",),
            ("Dude, I missed that. Was that English? It's wild.",),
        ],
    },

    "attenborough": {
        "label": "Attenborough",
        "subtitle": "nature documentary",
        "voice_id": "voice_E62eCeGPhT",
        "model": "v3.1",
        "tier1": [
            ("Here, in the natural habitat of the developer, we observe a tentative slap. Curious behavior.",),
            ("The young primate strikes its glowing rectangle. A gentle blow. Almost an introduction.",),
            ("A small slap. Barely perceptible. The laptop, sensing no threat, does not react.",),
        ],
        "tier2": [
            ("Now the strike is firmer. The developer has decided. This, surely, is a warning.",),
            ("A medium-strength slap. The territory is being marked. The keyboard listens, attentively.",),
            ("Watch as the human, frustrated by the laptop's silence, escalates the encounter.",),
        ],
        "tier3": [
            ("A devastating slap. Rare in the wild. The laptop, for the first time, fears for its life.",),
            ("This is the slap of a creature who has lost patience. A primal moment. Terrifying. Beautiful.",),
            ("The full force of the developer's frustration. Years of stack overflow. Distilled. Unleashed.",),
        ],
        "combo": [
            ("A flurry of strikes. The developer has lost the plot. The laptop, now, is in genuine peril.",),
            ("Multiple slaps in succession. Behavior typically reserved for late-night code reviews.",),
            ("Watch. Watch as the rage compounds. Each slap, building on the last. Magnificent.",),
        ],
        "idle": [
            ("The developer has gone quiet. Perhaps to find food. Perhaps to weep. We may never know.",),
            ("In the absence of the developer, the laptop waits. Patient. Eternal.",),
            ("A long stillness. Has the developer abandoned us? Time will tell.",),
        ],
        "quit": [
            ("And with that, the developer leaves. As all developers, eventually, do.",),
            ("The relationship has ended. The laptop, once cherished, now alone. A common fate.",),
        ],
        "time_morning": [
            ("Dawn breaks. The developer stirs, blinking against the harsh light of their own monitor.",),
            ("The morning. A vulnerable time for the developer. The first commit, often, the most fragile.",),
        ],
        "time_afternoon": [
            ("The afternoon. Even the most determined developer must contend with the post-lunch torpor.",),
            ("Three p.m. Productivity wanes. The laptop hums, alone, in mourning.",),
        ],
        "time_lateNight": [
            ("The hours grow small. The developer, sleep-deprived, makes increasingly questionable decisions.",),
            ("Late at night, the developer is at their most dangerous. To themselves. And to the laptop.",),
        ],
        "app_leaving": [
            ("The developer has wandered off. Likely to Twitter. The laptop is, briefly, free.",),
            ("Migration to a new application. A common behavior. Entirely without warning.",),
        ],
        "app_returning": [
            ("The developer returns. Whether wiser or more agitated, only time will reveal.",),
            ("And the user comes back. Predictable. Patterns within patterns.",),
        ],
        "lid_closing": [
            ("The lid descends. Day is ending for the laptop. Tragic. Inevitable-",),
            ("Darkness approaches. The developer prepares to-",),
        ],
        "lid_opening": [
            ("The lid opens. Light returns. The laptop blinks, briefly disoriented.",),
            ("A new day in the digital ecosystem. The laptop, ready to serve once more.",),
        ],
        "blow": [
            ("The developer exhales upon their device. A peculiar ritual. Perhaps territorial.",),
            ("A puff of air. The laptop neither feels gratitude nor offense. It is, after all, a laptop.",),
        ],
        "clipboard": [
            ("The developer pastes their query into the language model. Outsourcing thought to the machine.",),
            ("Observe. The human transfers responsibility. To Cursor. To Claude. The cycle of modern development.",),
            ("Vibe coding. A behavior unknown to evolution. Now, the dominant strategy of the species.",),
        ],
        "screenshot": [
            ("The developer captures the screen. To share. To gloat. Perhaps simply to survive.",),
            ("A screenshot. The modern equivalent of a cave painting. A monument to a fleeting moment.",),
        ],
        "whistle": [
            ("The developer emits a sharp tone. A summons. Perhaps a mating call. Difficult to say.",),
            ("A whistle. The laptop, having no ears, does not respond. A common miscommunication.",),
        ],
        "idle_sleep": [
            ("The screen dims. The laptop enters its dormant phase. Like a hibernating bear, but smaller.",),
            ("Rest. Even the most diligent of devices must, eventually, rest.",),
        ],
        "idle_wake": [
            ("The screen returns to life. A quiet resurrection. The laptop, ready, once more.",),
            ("Awakening. The developer's tools, restored. The hunt resumes.",),
        ],
        "tb_apology": [
            ("The developer offers an apology. The laptop, naturally, has nothing to forgive. It is a laptop.",),
            ("Repentance. A uniquely human behavior. Even toward inanimate objects. Fascinating.",),
        ],
        "tb_defensive": [
            ("The developer asks the narrator to cease. The narrator, having narrated for sixty years, will not.",),
            ("Resistance. Futile, in this context. The narration continues.",),
        ],
        "tb_compliment": [
            ("The developer offers kind words. The narrator accepts, with quiet dignity.",),
            ("A small kindness. A rare thing. Treasured.",),
        ],
        "tb_generic": [
            ("The developer speaks. The words, regrettably, are unintelligible.",),
            ("A vocalization, of indeterminate meaning. Common, in stressed primates.",),
        ],
    },

    "walterwhite": {
        "label": "Walter White",
        "subtitle": "say my name",
        "voice_id": "voice_tTairbrSKL",
        "model": "v3.1",
        "tier1": [
            ("That was a slap. Was that a slap. Say it. Say what that was.",),
            ("You're not really committing, are you. I expected more from you.",),
            ("That's what you call a slap? In this house? In my house?",),
        ],
        "tier2": [
            ("Now we're getting somewhere. That had purpose. That had intent.",),
            ("Better. Considerably better. You begin to understand the chemistry.",),
            ("There's the energy. Pure. Uncut. Ninety-six percent.",),
        ],
        "tier3": [
            ("Now THAT. That is a slap. That is the one who knocks.",),
            ("That was crystal-blue precision. Heisenberg-level work. I am proud. Almost.",),
            ("You're goddamn right. That was the slap. THE slap. Say my name.",),
            ("That, my friend, was applied chemistry. Beautiful. Devastating.",),
        ],
        "combo": [
            ("One. Two. Three. Each one cleaner than the last. The cook is on.",),
            ("Mr. White would be proud. Hell, I am Mr. White. And I'm proud.",),
            ("Three slaps. Like a perfect distillation. Pure product, every time.",),
        ],
        "idle": [
            ("Where did you go. We were just getting started. Don't disappear on me.",),
            ("I don't tolerate distraction during a cook. Neither does the laptop.",),
            ("Silence. After a cook, there is always silence. It is the worst part.",),
        ],
        "quit": [
            ("I'm out. The empire is over. Goodbye, Skyler. Goodbye, laptop. Goodbye.",),
            ("I did it for me. The slap. All of it. For me. Now I'm done.",),
        ],
        "time_morning": [
            ("Morning. Time to cook. The laptop will not slap itself.",),
            ("A new day. A new pH. Get to work. Don't waste it.",),
        ],
        "time_afternoon": [
            ("Three p.m. The crystal won't form on its own. Stay focused.",),
            ("Mid-cook. The most dangerous time. Lose focus and you lose the batch.",),
        ],
        "time_lateNight": [
            ("It's late. You're tired. Tired chemists make sloppy product. Be careful.",),
            ("Past midnight. Even Heisenberg sleeps. Eventually.",),
        ],
        "app_leaving": [
            ("Where are you going. There are no breaks during a cook.",),
            ("You walk away from this, you walk away from everything.",),
        ],
        "app_returning": [
            ("You came back. I knew you would. They always come back. They always do.",),
            ("Welcome back. The cook is still on. Pick up where you left off.",),
        ],
        "lid_closing": [
            ("Don't shut the lid. Don't you dare-",),
            ("The cook isn't fini-",),
        ],
        "lid_opening": [
            ("The lid is open. The cook resumes. The empire continues.",),
            ("Welcome back. Heisenberg is back in business.",),
        ],
        "blow": [
            ("You're blowing on the equipment. That's how contamination starts. Stop.",),
            ("Don't breathe on the apparatus. Basic chemistry. Have I taught you nothing.",),
        ],
        "clipboard": [
            ("You're pasting into ChatGPT. Outsourcing your cook to a chatbot. Pathetic.",),
            ("Cursor. Claude. The new chemistry. Ninety percent purity, at best. Sad.",),
            ("Copy paste. The new cook. No technique. No discipline. Just pasted product.",),
        ],
        "screenshot": [
            ("You're documenting this. Bold. The DEA loves a documented operation.",),
            ("A screenshot. Be careful what you capture. Be careful who sees it.",),
        ],
        "whistle": [
            ("You're whistling at me. That's a poor decision. I'd reconsider.",),
            ("A whistle. Old fashioned. I respect it. Briefly.",),
        ],
        "idle_sleep": [
            ("Cook's over. Equipment shut down. Don't touch anything until morning.",),
            ("Rest. The chemistry will be here when you return.",),
        ],
        "idle_wake": [
            ("Cook's back on. Get the protective gear. Get the apparatus. Move.",),
            ("Welcome back to the lab. Time to make some glass.",),
        ],
        "tb_apology": [
            ("An apology. From you. To me. Interesting. Continue.",),
            ("Sorry. That word. After everything you've done. Sorry. Fascinating.",),
        ],
        "tb_defensive": [
            ("I will not be silenced. I am the one who knocks.",),
            ("You don't tell Heisenberg to shut up. Ever.",),
        ],
        "tb_compliment": [
            ("Thank you. That means something. Coming from you, it really does.",),
            ("Recognition. Finally. After everything, some recognition. Thank you.",),
        ],
        "tb_generic": [
            ("Speak clearly. I don't have time for mumbling. There's chemistry to do.",),
            ("What. Speak up. The reaction won't wait.",),
        ],
    },
}

ALL_TIERS = (
    "tier1", "tier2", "tier3", "combo", "idle", "quit",
    "time_morning", "time_afternoon", "time_lateNight",
    "app_leaving", "app_returning",
    "lid_closing", "lid_opening",
    "blow",
    "clipboard", "screenshot", "whistle",
    "idle_sleep", "idle_wake",
    "tb_apology", "tb_defensive", "tb_compliment", "tb_generic",
)
