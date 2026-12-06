"""TikTok slideshows for Peri Decoder: 10 posts x 5 slides (1080x1920).
Slide 1 = hook, slide 3 = call to action, slides 2/4/5 = value."""
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import os, json, random

W, H = 1080, 1920
F = '/usr/share/fonts/truetype/google-fonts/'
def font(name, s): return ImageFont.truetype(F + name, s)
SHOTS = '/tmp/pd/ci-out/'
OUT = os.path.dirname(os.path.abspath(__file__))

PALETTES = [  # top, bottom
    ((58, 22, 60), (14, 8, 20)), ((92, 34, 70), (22, 10, 28)), ((40, 24, 70), (12, 8, 24)),
    ((110, 44, 70), (30, 12, 26)), ((70, 30, 80), (18, 10, 26)),
]

def bg(pal):
    im = Image.new('RGB', (W, H)); d = ImageDraw.Draw(im)
    for y in range(H):
        t = y / H; d.line([(0, y), (W, y)], fill=tuple(int(pal[0][i] + (pal[1][i] - pal[0][i]) * t) for i in range(3)))
    # soft glows
    glow = Image.new('RGBA', (W, H), (0, 0, 0, 0)); g = ImageDraw.Draw(glow)
    g.ellipse([-250, -200, 650, 600], fill=(245, 110, 150, 90)); g.ellipse([500, 1250, 1400, 2150], fill=(255, 185, 120, 70))
    glow = glow.filter(ImageFilter.GaussianBlur(140))
    im.paste(glow, (0, 0), glow)
    return im

def wrap(d, text, f, maxw):
    lines = []
    for para in text.split('\n'):
        words, cur = para.split(' '), ''
        for w in words:
            t = (cur + ' ' + w).strip()
            if d.textlength(t, font=f) <= maxw: cur = t
            else: lines.append(cur); cur = w
        lines.append(cur)
    return lines

import re
EMO=re.compile('[\U0001F000-\U0001FFFF\u2600-\u27BF\uFE0F\u200D]')
def text_block(d, text, f, y, color=(255, 255, 255), maxw=880, gap=1.18, center=True):
    text = EMO.sub('', text).replace('  ', ' ').strip()
    if not text: return y
    for line in wrap(d, text, f, maxw):
        w = d.textlength(line, font=f)
        x = (W - w) / 2 if center else 100
        d.text((x, y), line, font=f, fill=color)
        y += int(f.size * gap)
    return y

def pill(d, text, y, f=None):
    text = EMO.sub('', text).strip()
    f = f or font('Poppins-Bold.ttf', 34)
    w = d.textlength(text, font=f) + 70
    d.rounded_rectangle([(W - w) / 2, y, (W + w) / 2, y + 74], 37, fill=(255, 255, 255, 40), outline=(255, 255, 255), width=2)
    d.text(((W - w) / 2 + 35, y + 14), text, font=f, fill=(255, 255, 255))

def phone(shot, width=560):
    s = Image.open(shot).convert('RGB')
    h = int(s.height * width / s.width); s = s.resize((width, h))
    m = Image.new('L', (width, h), 0); ImageDraw.Draw(m).rounded_rectangle([0, 0, width, h], 60, fill=255)
    frame = Image.new('RGBA', (width + 28, h + 28), (0, 0, 0, 0))
    ImageDraw.Draw(frame).rounded_rectangle([0, 0, width + 27, h + 27], 72, fill=(20, 14, 26))
    frame.paste(s, (14, 14), m)
    return frame

def watermark(d):
    f = font('Poppins-Medium.ttf', 30)
    t = 'Peri Decoder'
    d.text(((W - d.textlength(t, font=f)) / 2, 1660), t, font=f, fill=(255, 255, 255, 150))

def slide_hook(pal, kicker, hook, emoji_line):
    im = bg(pal); d = ImageDraw.Draw(im, 'RGBA')
    y = 470
    if kicker: pill(d, kicker, y); y += 140
    y = text_block(d, hook, font('Poppins-Bold.ttf', 92), y, maxw=900, gap=1.12)
    if emoji_line and EMO.sub('', emoji_line).strip(): text_block(d, emoji_line, font('Poppins-Medium.ttf', 46), y + 50, color=(255, 210, 190))
    text_block(d, 'swipe for more', font('Poppins-Medium.ttf', 36), 1560, color=(255, 255, 255, 170))
    return im

def slide_points(pal, title, points, num=None):
    im = bg(pal); d = ImageDraw.Draw(im, 'RGBA')
    y = 300
    if num: pill(d, num, y); y += 130
    y = text_block(d, title, font('Poppins-Bold.ttf', 70), y, maxw=900) + 50
    fb, fr = font('Poppins-Bold.ttf', 46), font('Poppins-Regular.ttf', 38)
    for head, body in points:
        d.rounded_rectangle([90, y, W - 90, y + 40], 0, fill=(0, 0, 0, 0))
        top = y
        y = text_block(d, head, fb, y + 34, maxw=800, center=False) + 6
        y = text_block(d, body, fr, y, color=(255, 225, 215), maxw=800, center=False) + 34
        d.rounded_rectangle([70, top, W - 70, y], 36, outline=(255, 255, 255, 60), width=2, fill=(255, 255, 255, 18))
        y += 26
    watermark(d)
    return im

def slide_cta(pal, line1, shot, line2):
    im = bg(pal); d = ImageDraw.Draw(im, 'RGBA')
    y = text_block(d, line1, font('Poppins-Bold.ttf', 62), 230, maxw=920)
    p = phone(SHOTS + shot, 540)
    crop = p.crop((0, 0, p.width, min(p.height, 1500 - y - 60)))
    im.paste(crop, ((W - crop.width) // 2, y + 40), crop)
    d = ImageDraw.Draw(im, 'RGBA')
    d.rounded_rectangle([120, 1400, W - 120, 1530], 65, fill=(245, 110, 150))
    f = font('Poppins-Bold.ttf', 44); t = line2
    d.text(((W - d.textlength(t, font=f)) / 2, 1436), t, font=f, fill=(255, 255, 255))
    text_block(d, 'free on the App Store · link in bio', font('Poppins-Medium.ttf', 32), 1555, color=(255, 255, 255, 190))
    return im

def slide_big(pal, big, small, foot=None):
    im = bg(pal); d = ImageDraw.Draw(im, 'RGBA')
    y = text_block(d, big, font('Poppins-Bold.ttf', 84), 520, maxw=900, gap=1.12) + 50
    y = text_block(d, small, font('Poppins-Regular.ttf', 44), y, color=(255, 225, 215), maxw=880)
    if foot: text_block(d, foot, font('Poppins-Medium.ttf', 34), 1440, color=(255, 255, 255, 170), maxw=860)
    watermark(d)
    return im

CTA = 'Decode your symptoms with Peri Decoder'
POSTS = [
 dict(slug='01_nobody_told_me', pal=0,
  s1=('things nobody told me', 'Symptoms I didn\'t know were perimenopause', '🔥 🌙 🧠 😤'),
  s2=('Part 1', [('Waking at 3 am every night', 'Progesterone helps you sleep. When it drops, many women wake up at 3–4 am, wide awake.'),
                 ('Itchy skin, even a "crawling" feeling', 'Less estrogen = less moisture and collagen in your skin.'),
                 ('Sudden rage', 'Hormone swings + bad sleep + stress = a very short fuse.')]),
  s3=('If this sounds like you, track it for 2 weeks 👇', '3_0.png', 'Peri Decoder · 1-min quiz'),
  s4=('Part 2', [('Achy joints in the morning', 'Estrogen helps control inflammation and lubricate joints.'),
                 ('Electric shock feeling', 'A quick zap under the skin, often right before a hot flash.'),
                 ('Heart palpitations', 'Common, but ALWAYS get them checked by a doctor.')]),
  s5=('You\'re not crazy.\nYou\'re not alone.', 'Perimenopause can last 4 to 10 years and can start in your late 30s.', 'Save this for the next time someone says "it\'s just stress".'),
  caption='Nobody warned me about #3 😅 Which one surprised you? 👇 #perimenopause #menopause #womenshealth #hormones #over40 #perimenopausesymptoms #hotflashes #3amwakeup'),
 dict(slug='02_bloodwork_normal', pal=1,
  s1=('POV', 'Your doctor says your bloodwork is "normal" but you feel awful', '🩸 🤷‍♀️'),
  s2=('Why this happens', [('Hormones swing day to day in perimenopause', 'One blood test is a snapshot. Your levels can be completely different next week.'),
                           ('Many doctors diagnose by symptoms', 'Your age + your symptoms + your cycle changes are the real clues.')]),
  s3=('So bring the symptoms, written down 📋', '3_6.png', 'Get your doctor report'),
  s4=('What to track', [('Which symptoms, how strong, how often', 'Hot flashes, sleep, mood, brain fog, joints…'),
                        ('Your cycle length', 'Changes of 7+ days are a classic early sign.'),
                        ('Your triggers', 'Wine, coffee, stress, sugar.')]),
  s5=('Walk in with proof.', 'A one-page summary helps your doctor see the pattern in one minute.', 'Not medical advice. Always talk to your doctor.'),
  caption='Normal bloodwork doesn\'t mean it\'s "all in your head" 💛 #perimenopause #womenshealth #menopausesupport #doctorvisit #hormonehealth #over40women #midlifewomen'),
 dict(slug='03_late_30s', pal=2,
  s1=('wait, what?', 'Perimenopause can start in your late 30s', '⏳ 38? 41? 44?'),
  s2=('Early signs', [('Your cycle changes', 'Shorter, longer, heavier, or skipping a month.'),
                      ('Sleep gets weird', 'Hard to fall asleep or waking at 3 am.'),
                      ('PMS feels stronger', 'More anxiety, irritability or tender breasts.')]),
  s3=('Take the 1-minute quiz 👇', '3_10.png', 'Is it perimenopause?'),
  s4=('Also common', [('Brain fog', 'Losing words mid-sentence.'), ('Fatigue', 'Exhausted even after 8 hours.'), ('Night sweats', 'Waking up hot and damp.')]),
  s5=('It\'s not "too early" to ask.', 'If your body is changing, you deserve answers at any age.', 'Share with a friend in her late 30s 💌'),
  caption='Most of us thought this was a 50+ thing 😳 #perimenopause #30something #womenover35 #hormones #cyclechanges #womenshealth #perimenopauseawareness'),
 dict(slug='04_brain_fog', pal=3,
  s1=('brain fog explained', 'You\'re not getting "dumb". It might be estrogen.', '🧠💭'),
  s2=('What\'s happening', [('Estrogen supports memory and focus', 'When it swings, many women forget words and lose their train of thought.'),
                            ('Around 6 in 10 women notice it', 'It\'s one of the most common perimenopause symptoms.'),
                            ('It\'s usually temporary', 'Most women say it improves after the transition.')]),
  s3=('Decode your own brain fog 👇', '3_5.png', 'Decode it in Peri Decoder'),
  s4=('What often helps', [('Protect your sleep', 'Bad nights make fog much worse.'), ('Move every day', 'Exercise improves focus.'), ('Lists, one task at a time', 'And go easy on alcohol.')]),
  s5=('When to see a doctor', 'If memory problems get worse quickly, or worry you or your family, get checked.', 'Save this for your next foggy day 🌫️'),
  caption='The "what was I saying?" era 🙃 #brainfog #perimenopause #menopausebrain #womenshealth #estrogen #over40 #midlife'),
 dict(slug='05_3am', pal=4,
  s1=('every. single. night.', 'Why you wake up at 3 am in your 40s', '🌙 3:07 am'),
  s2=('The hormone link', [('Progesterone calms you', 'As it drops, sleep gets lighter.'), ('Estrogen helps regulate sleep', 'Swings can wake you up, even without night sweats.'), ('Night sweats wake you too', 'Hot flashes that happen in your sleep.')]),
  s3=('Track your nights and spot the pattern 👇', '3_2.png', 'Try Peri Decoder free'),
  s4=('What often helps', [('Same bedtime and wake time', 'Every day, even weekends.'), ('Cool, dark room', 'Breathable bedding, screens off 1 h before.'), ('No caffeine after noon, less wine at night', 'Check if it changes your nights.')]),
  s5=('CBT for insomnia works.', 'It has strong evidence. Ask your doctor about it, and about treatment options.', 'If you snore loudly or stop breathing at night, see a doctor.'),
  caption='Who else is awake right now? 🙋‍♀️ #3amclub #insomnia #perimenopause #sleep #nightsweats #menopausesleep #womenover40'),
 dict(slug='06_hot_flash_triggers', pal=0,
  s1=('hot flash triggers', 'That glass of wine might be making your hot flashes worse', '🍷 ☕️ 🌶️'),
  s2=('Common triggers', [('Alcohol 🍷', 'Especially in the evening.'), ('Caffeine ☕️', 'Coffee, energy drinks.'), ('Spicy food 🌶️', 'And very hot drinks.'), ('Stress 😵‍💫', 'And hot, stuffy rooms.')]),
  s3=('Find YOUR triggers 👇', '3_2.png', 'Decode your triggers'),
  s4=('Why it happens', [('Your brain\'s thermostat changes', 'Swinging estrogen makes it read normal temperatures as "too hot".'), ('So it overreacts', 'Opens blood vessels and makes you sweat to cool down.')]),
  s5=('Everyone\'s triggers are different.', 'Tag what you had each day for a few weeks. The pattern shows up.', 'Talk to your doctor about hormonal and non-hormonal treatments.'),
  caption='Mine is coffee 😭 what\'s yours? #hotflashes #perimenopause #menopausesymptoms #hormones #womenshealth #nightsweats #over40'),
 dict(slug='07_questions_doctor', pal=1,
  s1=('screenshot this 📸', '5 questions to ask your doctor about perimenopause', '📋'),
  s2=('Ask these', [('1. Could my symptoms be perimenopause?', ''), ('2. Which tests do you recommend?', 'Thyroid, iron, vitamin D…'), ('3. What are my options, hormonal and non-hormonal?', '')]),
  s3=('Bring a one-page symptom report 👇', '3_6.png', 'Make your doctor report'),
  s4=('And these', [('4. What can I do about my top symptoms?', 'Be specific: sleep, hot flashes, mood…'), ('5. When should I come back?', 'And what changes should worry me?')]),
  s5=('Write it down before you go.', 'Appointments go fast. Your notes are your voice.', 'Share with someone who has an appointment soon 💌'),
  caption='Don\'t leave the appointment without asking these 💛 #perimenopause #doctorappointment #womenshealth #menopause #hrt #advocateforyourself'),
 dict(slug='08_rage', pal=2,
  s1=('perimenopause rage is real', 'Snapping at everyone lately? It might be hormones.', '😤🔥'),
  s2=('Why it happens', [('Estrogen & progesterone affect mood chemicals', 'When they swing, emotions feel bigger and change faster.'), ('Bad sleep makes it worse', 'Tired brain = shorter fuse.'), ('Stress adds up', 'Work, kids, parents… all at once.')]),
  s3=('Track your mood and see the pattern 👇', '3_0.png', 'Check in with Peri Decoder'),
  s4=('What often helps', [('Pause and breathe', 'In for 4, out for 6.'), ('Move your body', 'Exercise is a great outlet.'), ('Tell people what\'s going on', 'It helps them understand.')]),
  s5=('You\'re not a bad person.', 'If it affects your relationships or you feel out of control, talk to your doctor. Help exists.', 'Tag someone who gets it 🫶'),
  caption='Felt this one 😅 #perimenopauserage #perimenopause #moodswings #hormones #momlife #womenover40 #menopause'),
 dict(slug='09_cycle_7_days', pal=3,
  s1=('your period is talking', 'The early perimenopause sign hiding in your cycle', '📅'),
  s2=('Look at your cycle length', [('It varies by 7+ days?', 'Example: 24 days, then 33, then 26.'), ('That\'s a classic early sign', 'Ovulation becomes less regular.')]),
  s3=('Log your periods, we count it for you 👇', '3_2.png', 'Track your cycle free'),
  s4=('Other cycle changes', [('Heavier or longer periods', 'Soaking a pad every 1–2 hours? See a doctor.'), ('Skipped months', 'Then a period out of nowhere.'), ('Worse PMS', 'More mood swings or tender breasts.')]),
  s5=('See a doctor for:', 'Bleeding after sex, between periods, or any bleeding after 12 months without a period.', 'Save this 📌'),
  caption='Start counting your cycle days 📅 #periodtalk #perimenopause #cycletracking #irregularperiods #womenshealth #hormones'),
 dict(slug='10_tracked_30_days', pal=4,
  s1=('I tracked my perimenopause symptoms for 30 days', 'Here\'s what I learned', '📈'),
  s2=('What I found', [('My #1 symptom wasn\'t hot flashes', 'It was waking up at 3 am.'), ('Wine made my next day worse', 'My symptom load went way up on wine days.'), ('Exercise days were better', 'Every time.')]),
  s3=('This is the app I used 👇', '3_0.png', 'Peri Decoder · free'),
  s4=('What I did with it', [('I printed the doctor report', 'One page: symptoms, cycle, triggers.'), ('My doctor actually listened', 'We talked about real options.')]),
  s5=('20 seconds a day.', 'That\'s all it took to finally understand what my body was doing.', 'Not medical advice. Talk to your doctor.'),
  caption='Data doesn\'t lie 📊 Would you try this? #perimenopause #symptomtracker #menopause #womenshealth #healthjourney #over40 #selfcare'),
]

if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    md = ['# TikTok slideshows: Peri Decoder\n', 'Post as a TikTok photo carousel (5 photos). Add a trending sound at low volume. Slide 3 = call to action.\n']
    for p in POSTS:
        pal = PALETTES[p['pal']]; folder = os.path.join(OUT, p['slug']); os.makedirs(folder, exist_ok=True)
        slides = [slide_hook(pal, *p['s1']), slide_points(pal, '', p['s2'][1], p['s2'][0]) if isinstance(p['s2'][1], list) else None,
                  slide_cta(pal, *p['s3']), slide_points(pal, '', p['s4'][1], p['s4'][0]), slide_big(pal, *p['s5'])]
        for i, s in enumerate(slides, 1): s.save(os.path.join(folder, f'{i}.png'))
        md.append(f"\n## {p['slug']}\n**Hook:** {p['s1'][1]}\n\n**Caption:** {p['caption']}\n")
    open(os.path.join(OUT, 'CAPTIONS.md'), 'w').write('\n'.join(md))
    print('done')
