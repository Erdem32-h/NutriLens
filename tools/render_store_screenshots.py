"""Render high-craft Cozy UI store screenshots for App Store (1242x2688) and
Google Play (1080x1920) in TR and EN using Playwright + bundled Plus Jakarta Sans.

Usage:
    python tools/render_store_screenshots.py
"""
from __future__ import annotations

import base64
from pathlib import Path
from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[1]
FONTS_DIR = ROOT / "assets" / "fonts"
OUT_ROOT = ROOT / "store_assets" / "v1_5_4"


def _font_face_css() -> str:
    weights = [
        ("Regular", 400),
        ("Medium", 500),
        ("SemiBold", 600),
        ("Bold", 700),
        ("ExtraBold", 800),
    ]
    blocks = []
    for name, weight in weights:
        ttf = FONTS_DIR / f"PlusJakartaSans-{name}.ttf"
        if not ttf.exists():
            continue
        b64 = base64.b64encode(ttf.read_bytes()).decode("ascii")
        blocks.append(
            f"@font-face {{ font-family: 'Plus Jakarta Sans'; font-weight: {weight}; "
            f"src: url(data:font/ttf;base64,{b64}) format('truetype'); }}"
        )
    return "\n".join(blocks)


COPY = {
    "tr": {
        "nav": ["Tara", "Geçmiş", "Öğünlerim", "Profil"],
        "c1": {
            "eyebrow": "BARKOD & HP SKORU",
            "title": "Barkodu okut,<br><span>gerçek puanını</span> gör.",
            "sub": "Katkı yükü, NOVA işlenmişlik ve besin kalitesi tek bakışta.",
            "prod_name": "Organik Yulaflı Granola",
            "prod_brand": "Doğal Fırın · 350 g",
            "score": "86",
            "verdict": "Temiz Seçim",
            "verdict_sub": "Katkı maddesi yok · Düşük şeker · Yüksek lif",
            "b1_k": "Şeker", "b1_v": "4.2 g", "b1_t": "Düşük",
            "b2_k": "Katkı (E)", "b2_v": "0", "b2_t": "Temiz",
            "b3_k": "İşlenmişlik", "b3_v": "NOVA 1", "b3_t": "Doğal",
            "b4_k": "Lif", "b4_v": "9.4 g", "b4_t": "Yüksek",
            "tabs": ["Özet", "İçindekiler", "Besin"],
            "ing_title": "İçindekiler",
            "ing_body": "Tam yulaf ezmesi (%68), hurma özü, badem (%10), kabak çekirdeği, soğuk sıkım zeytinyağı, tarçın.",
        },
        "c2": {
            "eyebrow": "KIYAS & TAĞŞİŞ KONTROLÜ",
            "title": "Aynı rafta hangisi<br><span>daha temiz?</span>",
            "sub": "İki ürünü yan yana kıyasla, Tarım Bakanlığı tağşiş uyarılarını anında gör.",
            "screen_title": "Ürün Karşılaştırma",
            "a_name": "Sade Bademli Bar", "a_score": "84", "a_tag": "Daha Temiz",
            "b_name": "Çikolatalı Gofret", "b_score": "29", "b_tag": "Yüksek Risk",
            "rows": [
                ("Şeker (100g)", "6.5 g", "38.2 g"),
                ("Katkı Maddesi", "0 adet", "5 adet"),
                ("NOVA Grubu", "NOVA 2", "NOVA 4"),
                ("Protein", "11.4 g", "4.1 g"),
            ],
            "alert_title": "Taklit & Tağşiş Kontrolü Aktif",
            "alert_body": "Tarım ve Orman Bakanlığı resmi listeleriyle otomatik eşleştirilir.",
        },
        "c3": {
            "eyebrow": "E-KODU & BESİN REHBERİ",
            "title": "Arka etiketteki<br><span>E kodlarının Türkçesi.</span>",
            "sub": "Katkı riskleri, kişisel alerjen uyarıları ve 36 besinlik rehber.",
            "screen_title": "İçerik & Katkı Analizi",
            "allergen": "Alerjen Uyarısı: Süt & Soya Lesitini içerir",
            "chips": [
                ("E621", "Monosodyum Glutamat", "Yüksek Risk", "risk-high"),
                ("E471", "Yağ Asitleri Mono/Digliserit", "Orta Risk", "risk-mid"),
                ("E322", "Ayçiçek Lesitini", "Düşük Risk", "risk-low"),
            ],
            "guide_eyebrow": "BESİN REHBERİ · 36 BESİN",
            "guide_title": "Magnezyum (Mg)",
            "guide_body": "Enerji metabolizması, kas fonksiyonu ve yorgunluğun azalmasına katkı sağlar.",
            "guide_pills": ["Ispanak", "Kabak Çekirdeği", "Badem"],
        },
        "c4": {
            "eyebrow": "AI ÖĞÜN & SU TAKİBİ",
            "title": "Tabağını çek,<br><span>kalorini ve suyunu</span> tut.",
            "sub": "Fotoğrafla anında kalori & makro tahmini, tek dokunuşla su hedefi.",
            "screen_title": "Öğünlerim",
            "water_title": "7 / 10 bardak",
            "water_btn": "+1 bardak",
            "cal_val": "1.420",
            "cal_goal": "/ 2.000 kcal",
            "cal_sub": "Bugün · 3 öğün",
            "m_p": "Protein 84g", "m_k": "Karb 156g", "m_y": "Yağ 48g",
            "meal_name": "Izgara Tavuk & Kinoa Salata",
            "meal_meta": "Öğle · Ev yapımı · AI tahmini",
            "meal_kcal": "480 kcal",
        },
        "c5": {
            "eyebrow": "ANA EKRAN WIDGET'I",
            "title": "Uygulamayı açmadan<br><span>tek dokunuşla +1 Su.</span>",
            "sub": "Günlük kalori, makro dengesi ve su takibi doğrudan ana ekranında.",
            "w_eyebrow": "BUGÜN",
            "w_meals": "3 öğün",
            "w_water": "💧 7/10",
            "w_scan": "Tara",
            "w_add": "+1 Su",
            "badge": "Uygulamayı açmadan anında güncellenir",
            "f_title": "Hızlı & Sade Günlük Ritim",
            "f_items": [
                "Ana ekrandan tek tıkla +1 su ekle",
                "Günlük kalori & P/K/Y makro barları",
                "Tek dokunuşla barkod & öğün kamerası",
            ],
        },
    },
    "en": {
        "nav": ["Scan", "History", "Meals", "Profile"],
        "c1": {
            "eyebrow": "BARCODE & HP SCORE",
            "title": "Scan the barcode,<br><span>see the real score.</span>",
            "sub": "Additive load, NOVA processing and nutrition quality at a glance.",
            "prod_name": "Organic Oat & Almond Granola",
            "prod_brand": "Pure Bakery · 350 g",
            "score": "86",
            "verdict": "Clean Choice",
            "verdict_sub": "No additives · Low sugar · High fiber",
            "b1_k": "Sugar", "b1_v": "4.2 g", "b1_t": "Low",
            "b2_k": "Additives", "b2_v": "0", "b2_t": "Clean",
            "b3_k": "Processing", "b3_v": "NOVA 1", "b3_t": "Minimal",
            "b4_k": "Fiber", "b4_v": "9.4 g", "b4_t": "High",
            "tabs": ["Summary", "Ingredients", "Nutrition"],
            "ing_title": "Ingredients",
            "ing_body": "Whole grain oats (68%), date extract, almonds (10%), pumpkin seeds, cold-pressed olive oil, cinnamon.",
        },
        "c2": {
            "eyebrow": "COMPARE & CHOOSE CLEANER",
            "title": "Which one on the shelf<br><span>is cleaner?</span>",
            "sub": "Compare two products side by side and spot hidden additives instantly.",
            "screen_title": "Product Comparison",
            "a_name": "Almond Oat Bar", "a_score": "84", "a_tag": "Cleaner",
            "b_name": "Choco Wafer", "b_score": "29", "b_tag": "High Risk",
            "rows": [
                ("Sugar (100g)", "6.5 g", "38.2 g"),
                ("Additives", "0", "5"),
                ("NOVA Group", "NOVA 2", "NOVA 4"),
                ("Protein", "11.4 g", "4.1 g"),
            ],
            "alert_title": "Transparent Score Breakdown",
            "alert_body": "Every score explains additives, processing level, sugar, fat & salt.",
        },
        "c3": {
            "eyebrow": "E-NUMBERS & NUTRIENT GUIDE",
            "title": "Every E-number<br><span>decoded clearly.</span>",
            "sub": "Additive risk tiers, personal allergen alerts and 36-nutrient guide.",
            "screen_title": "Ingredients & Additives",
            "allergen": "Allergen Alert: Contains Milk & Soy Lecithin",
            "chips": [
                ("E621", "Monosodium Glutamate", "High Risk", "risk-high"),
                ("E471", "Mono- & Diglycerides", "Moderate", "risk-mid"),
                ("E322", "Sunflower Lecithin", "Low Risk", "risk-low"),
            ],
            "guide_eyebrow": "NUTRIENT GUIDE · 36 NUTRIENTS",
            "guide_title": "Magnesium (Mg)",
            "guide_body": "Supports energy metabolism, muscle function, and helps reduce fatigue.",
            "guide_pills": ["Spinach", "Pumpkin Seeds", "Almonds"],
        },
        "c4": {
            "eyebrow": "AI MEALS & WATER TRACKER",
            "title": "Snap your plate,<br><span>track calories & water.</span>",
            "sub": "Instant AI calorie & macro estimates plus one-tap daily hydration.",
            "screen_title": "My Meals",
            "water_title": "7 / 10 glasses",
            "water_btn": "+1 glass",
            "cal_val": "1,420",
            "cal_goal": "/ 2,000 kcal",
            "cal_sub": "Today · 3 meals",
            "m_p": "Protein 84g", "m_k": "Carbs 156g", "m_y": "Fat 48g",
            "meal_name": "Grilled Chicken & Quinoa Bowl",
            "meal_meta": "Lunch · Homemade · AI estimate",
            "meal_kcal": "480 kcal",
        },
        "c5": {
            "eyebrow": "HOME SCREEN WIDGET",
            "title": "Log +1 Water<br><span>without opening the app.</span>",
            "sub": "Today's calories, macro balance and 1-tap hydration right on your home screen.",
            "w_eyebrow": "TODAY",
            "w_meals": "3 meals",
            "w_water": "💧 7/10",
            "w_scan": "Scan",
            "w_add": "+1 Water",
            "badge": "Updates in-place — never interrupts your flow",
            "f_title": "Effortless Daily Rhythm",
            "f_items": [
                "1-tap +1 water straight from home screen",
                "Live daily calories & P/C/F macro bars",
                "Instant jump to barcode & meal camera",
            ],
        },
    },
}


def build_html(lang: str, card_key: str, width: int, height: int) -> str:
    c = COPY[lang][card_key]
    nav_labels = COPY[lang]["nav"]
    scale = width / 1242.0
    compact = height / width < 1.9  # Play Store 1080x1920 is shorter than 6.5" iOS

    def bottom_nav(active_idx: int) -> str:
        icons = ["⌖", "◷", "🍽", "○"]
        items = "".join(
            f'<div class="nav-it {"on" if i == active_idx else ""}"><i>{icons[i]}</i><span>{nav_labels[i]}</span></div>'
            for i in range(4)
        )
        return f'<div class="cozy-nav">{items}</div>'

    themes = {
        "c1": ("linear-gradient(160deg, #092216 0%, #113D27 52%, #1A5E3D 100%)", "#FFFFFF", "#7CE8AF", "rgba(255,255,255,0.78)"),
        "c2": ("linear-gradient(160deg, #F5F4EE 0%, #E7F3EC 100%)", "#0F241A", "#157347", "#486054"),
        "c3": ("linear-gradient(160deg, #0D1F17 0%, #153325 55%, #1E4936 100%)", "#FFFFFF", "#86EFAC", "rgba(255,255,255,0.78)"),
        "c4": ("linear-gradient(160deg, #F6F5F0 0%, #E3F2FD 100%)", "#0F241A", "#0369A1", "#486054"),
        "c5": ("linear-gradient(160deg, #071911 0%, #0E3121 55%, #175036 100%)", "#FFFFFF", "#7DD3FC", "rgba(255,255,255,0.78)"),
    }
    bg, ink, accent, sub_ink = themes[card_key]

    if card_key == "c1":
        screen = f"""
        <div class="cozy-screen">
          <div class="wash-top"></div>
          <div class="top-bar">
            <div class="circle-btn">‹</div>
            <div class="top-actions"><div class="circle-btn">↗</div><div class="circle-btn">♡</div><div class="circle-btn">•••</div></div>
          </div>
          <div class="hero-card">
            <div class="prod-row">
              <div class="prod-thumb">🥣</div>
              <div>
                <div class="prod-name">{c['prod_name']}</div>
                <div class="prod-brand">{c['prod_brand']}</div>
              </div>
            </div>
            <div class="arc-wrap">
              <svg viewBox="0 0 260 110" class="arc-svg">
                <path d="M 24 96 A 106 106 0 0 1 66 28" fill="none" stroke="#EF4444" stroke-width="14" stroke-linecap="round" opacity="0.25"/>
                <path d="M 76 22 A 106 106 0 0 1 124 12" fill="none" stroke="#F97316" stroke-width="14" stroke-linecap="round" opacity="0.25"/>
                <path d="M 136 12 A 106 106 0 0 1 184 22" fill="none" stroke="#EAB308" stroke-width="14" stroke-linecap="round" opacity="0.25"/>
                <path d="M 194 28 A 106 106 0 0 1 236 96" fill="none" stroke="#16A34A" stroke-width="14" stroke-linecap="round"/>
                <circle cx="222" cy="58" r="9" fill="#FFFFFF" stroke="#16A34A" stroke-width="5"/>
              </svg>
              <div class="arc-score">{c['score']}<span>/100</span></div>
            </div>
            <div class="verdict-pill">● {c['verdict']}</div>
            <div class="verdict-sub">{c['verdict_sub']}</div>
          </div>
          <div class="bento-grid">
            <div class="bento mint"><div class="bk">{c['b1_k']}</div><div class="bv">{c['b1_v']}</div><div class="bt">{c['b1_t']}</div></div>
            <div class="bento mint"><div class="bk">{c['b2_k']}</div><div class="bv">{c['b2_v']}</div><div class="bt">{c['b2_t']}</div></div>
            <div class="bento sky"><div class="bk">{c['b3_k']}</div><div class="bv">{c['b3_v']}</div><div class="bt">{c['b3_t']}</div></div>
            <div class="bento amber"><div class="bk">{c['b4_k']}</div><div class="bv">{c['b4_v']}</div><div class="bt">{c['b4_t']}</div></div>
          </div>
          <div class="pill-tabs">
            <span class="active">{c['tabs'][0]}</span><span>{c['tabs'][1]}</span><span>{c['tabs'][2]}</span>
          </div>
          <div class="ing-card">
            <div class="ing-h">{c['ing_title']}</div>
            <div class="ing-p">{c['ing_body']}</div>
          </div>
          <div class="flex-spacer"></div>
          {bottom_nav(0)}
        </div>
        """
    elif card_key == "c2":
        rows_html = "".join(
            f'<div class="cmp-row"><span class="cr-lbl">{r[0]}</span><span class="cr-a">{r[1]}</span><span class="cr-b">{r[2]}</span></div>'
            for r in c["rows"]
        )
        screen = f"""
        <div class="cozy-screen">
          <div class="screen-hdr">{c['screen_title']}</div>
          <div class="cmp-pair">
            <div class="cmp-card good">
              <div class="cmp-badge good">{c['a_tag']}</div>
              <div class="cmp-score good">{c['a_score']}</div>
              <div class="cmp-name">{c['a_name']}</div>
            </div>
            <div class="cmp-vs">VS</div>
            <div class="cmp-card bad">
              <div class="cmp-badge bad">{c['b_tag']}</div>
              <div class="cmp-score bad">{c['b_score']}</div>
              <div class="cmp-name">{c['b_name']}</div>
            </div>
          </div>
          <div class="cmp-table">{rows_html}</div>
          <div class="alert-box">
            <div class="alert-ic">🛡️</div>
            <div>
              <div class="alert-t">{c['alert_title']}</div>
              <div class="alert-b">{c['alert_body']}</div>
            </div>
          </div>
          <div class="flex-spacer"></div>
          {bottom_nav(1)}
        </div>
        """
    elif card_key == "c3":
        chips_html = "".join(
            f'<div class="add-row"><div><span class="e-code {ch[3]}">{ch[0]}</span><span class="e-name">{ch[1]}</span></div><span class="e-tier {ch[3]}">{ch[2]}</span></div>'
            for ch in c["chips"]
        )
        pills_html = "".join(f'<span class="g-pill">{p}</span>' for p in c["guide_pills"])
        screen = f"""
        <div class="cozy-screen">
          <div class="screen-hdr">{c['screen_title']}</div>
          <div class="allergen-bar">⚠️ {c['allergen']}</div>
          <div class="add-card">{chips_html}</div>
          <div class="guide-card">
            <div class="guide-eyebrow">{c['guide_eyebrow']}</div>
            <div class="guide-title">{c['guide_title']}</div>
            <div class="guide-body">{c['guide_body']}</div>
            <div class="guide-pills">{pills_html}</div>
          </div>
          <div class="flex-spacer"></div>
          {bottom_nav(0)}
        </div>
        """
    elif card_key == "c4":
        glasses = "".join(
            f'<span class="gl {"full" if i < 7 else ""}"></span>' for i in range(10)
        )
        screen = f"""
        <div class="cozy-screen">
          <div class="screen-hdr">{c['screen_title']}</div>
          <div class="water-card">
            <div class="wc-top">
              <div class="wc-title">💧 {c['water_title']}</div>
              <div class="wc-btn">{c['water_btn']}</div>
            </div>
            <div class="wc-glasses">{glasses}</div>
          </div>
          <div class="cal-card">
            <div class="cal-ring">
              <div class="cal-inner">
                <div class="cal-num">{c['cal_val']}</div>
                <div class="cal-unit">kcal</div>
              </div>
            </div>
            <div class="cal-info">
              <div class="cal-sub">{c['cal_sub']}</div>
              <div class="cal-goal">{c['cal_goal']}</div>
              <div class="macro-pills">
                <span class="mp p">{c['m_p']}</span>
                <span class="mp k">{c['m_k']}</span>
                <span class="mp y">{c['m_y']}</span>
              </div>
            </div>
          </div>
          <div class="meal-card">
            <div class="meal-pic">🥗</div>
            <div class="meal-txt">
              <div class="meal-name">{c['meal_name']}</div>
              <div class="meal-meta">{c['meal_meta']}</div>
            </div>
            <div class="meal-kcal">{c['meal_kcal']}</div>
          </div>
          <div class="flex-spacer"></div>
          {bottom_nav(2)}
        </div>
        """
    else:
        items_html = "".join(f'<div class="wf-item"><span>✓</span>{it}</div>' for it in c["f_items"])
        screen = f"""
        <div class="home-screen">
          <div class="hs-time">09:41</div>
          <div class="nl-widget">
            <div class="w-hdr">
              <span class="w-eye">{c['w_eyebrow']}</span>
              <span class="w-pill">{c['w_meals']}</span>
            </div>
            <div class="w-kcal">1.420 <span>kcal</span></div>
            <div class="w-glass">
              <div class="w-wrow">
                <span class="w-wtxt">{c['w_water']}</span>
                <div class="w-track"><div class="w-fill water" style="width:70%"></div></div>
              </div>
              <div class="w-mrow"><span>P %32</span><div class="w-track sm"><div class="w-fill p" style="width:32%"></div></div></div>
              <div class="w-mrow"><span>K %44</span><div class="w-track sm"><div class="w-fill k" style="width:44%"></div></div></div>
              <div class="w-mrow"><span>Y %24</span><div class="w-track sm"><div class="w-fill y" style="width:24%"></div></div></div>
            </div>
            <div class="w-btns">
              <div class="w-btn scan">⌖ {c['w_scan']}</div>
              <div class="w-btn water pulse">💧 {c['w_add']}</div>
            </div>
          </div>
          <div class="w-callout">↑ {c['badge']}</div>
          <div class="wf-box">
            <div class="wf-title">{c['f_title']}</div>
            {items_html}
          </div>
          <div class="flex-spacer"></div>
          <div class="hs-dock">
            <div class="dock-ic">📞</div>
            <div class="dock-ic">💬</div>
            <div class="dock-ic nl">🌿</div>
            <div class="dock-ic">📷</div>
          </div>
        </div>
        """

    return f"""<!DOCTYPE html>
<html lang="{lang}">
<head>
<meta charset="UTF-8">
<style>
  {_font_face_css()}
  * {{ margin: 0; padding: 0; box-sizing: border-box; }}
  html, body {{
    width: {width}px; height: {height}px; overflow: hidden;
    font-family: 'Plus Jakarta Sans', -apple-system, BlinkMacSystemFont, sans-serif;
  }}
  .canvas {{
    width: {width}px; height: {height}px;
    background: {bg};
    position: relative;
    display: flex; flex-direction: column; align-items: center;
    padding: {round((110 if not compact else 64) * scale)}px {round(84 * scale)}px 0;
  }}
  .eyebrow {{
    font-size: {round(26 * scale)}px; font-weight: 800; letter-spacing: 0.14em;
    color: {accent}; margin-bottom: {round(24 * scale)}px; text-transform: uppercase;
  }}
  .headline {{
    font-size: {round((84 if not compact else 72) * scale)}px; font-weight: 800;
    line-height: 1.08; letter-spacing: -0.03em; color: {ink};
    text-align: center; margin-bottom: {round(22 * scale)}px;
  }}
  .headline span {{ color: {accent}; }}
  .sub {{
    font-size: {round((34 if not compact else 30) * scale)}px; font-weight: 500;
    line-height: 1.38; color: {sub_ink}; text-align: center;
    max-width: {round(980 * scale)}px;
    margin-bottom: {round((58 if not compact else 34) * scale)}px;
  }}
  .phone {{
    width: {round(960 * scale)}px;
    flex: 1;
    max-height: {round((1920 if not compact else 1500) * scale)}px;
    background: #101614;
    border-radius: {round(96 * scale)}px;
    padding: {round(26 * scale)}px;
    margin-bottom: {round((54 if not compact else 24) * scale)}px;
    box-shadow: 0 {round(40 * scale)}px {round(100 * scale)}px rgba(0,0,0,0.34);
    display: flex; flex-direction: column;
  }}
  .phone-inner {{
    flex: 1;
    border-radius: {round(74 * scale)}px;
    overflow: hidden;
    position: relative;
    background: #F8F7F4;
  }}
  .flex-spacer {{ flex: 1; }}
  .cozy-nav {{
    display: flex; justify-content: space-around; align-items: center;
    background: #FFFFFF; border-radius: {round(36 * scale)}px;
    padding: {round(18 * scale)}px {round(16 * scale)}px;
    box-shadow: 0 {round(8 * scale)}px {round(28 * scale)}px rgba(15,36,26,0.08);
  }}
  .nav-it {{
    display: flex; flex-direction: column; align-items: center; gap: {round(4 * scale)}px;
    color: #7B8B82; font-size: {round(20 * scale)}px; font-weight: 700;
  }}
  .nav-it i {{ font-style: normal; font-size: {round(30 * scale)}px; line-height: 1; }}
  .nav-it.on {{ color: #15803D; }}
  .hs-dock {{
    display: flex; justify-content: space-around; align-items: center;
    background: rgba(255,255,255,0.14); border-radius: {round(40 * scale)}px;
    padding: {round(20 * scale)}px;
  }}
  .dock-ic {{
    width: {round(104 * scale)}px; height: {round(104 * scale)}px; border-radius: {round(26 * scale)}px;
    background: rgba(255,255,255,0.16); display: flex; align-items: center; justify-content: center;
    font-size: {round(48 * scale)}px;
  }}
  .dock-ic.nl {{ background: linear-gradient(135deg, #0B2619, #1C6B46); border: 2px solid rgba(255,255,255,0.28); }}
  .notch {{
    position: absolute; top: {round(18 * scale)}px; left: 50%; transform: translateX(-50%);
    width: {round(210 * scale)}px; height: {round(46 * scale)}px;
    background: #101614; border-radius: 999px; z-index: 20;
  }}
  .cozy-screen {{
    height: 100%; background: #F8F7F4;
    padding: {round(92 * scale)}px {round(40 * scale)}px {round(36 * scale)}px;
    display: flex; flex-direction: column; gap: {round(24 * scale)}px;
    position: relative;
  }}
  .wash-top {{
    position: absolute; top: 0; left: 0; right: 0; height: {round(360 * scale)}px;
    background: linear-gradient(180deg, rgba(22,163,74,0.14) 0%, rgba(248,247,244,0) 100%);
  }}
  .top-bar {{ display: flex; justify-content: space-between; align-items: center; z-index: 2; }}
  .top-actions {{ display: flex; gap: {round(14 * scale)}px; }}
  .circle-btn {{
    width: {round(74 * scale)}px; height: {round(74 * scale)}px; border-radius: 50%;
    background: #FFFFFF; color: #16261E; font-size: {round(30 * scale)}px; font-weight: 700;
    display: flex; align-items: center; justify-content: center;
    box-shadow: 0 {round(6 * scale)}px {round(18 * scale)}px rgba(15,36,26,0.06);
  }}
  .hero-card {{
    background: #FFFFFF; border-radius: {round(44 * scale)}px;
    padding: {round(34 * scale)}px; z-index: 2;
    box-shadow: 0 {round(12 * scale)}px {round(34 * scale)}px rgba(15,36,26,0.06);
    text-align: center;
  }}
  .prod-row {{ display: flex; align-items: center; gap: {round(22 * scale)}px; text-align: left; margin-bottom: {round(20 * scale)}px; }}
  .prod-thumb {{
    width: {round(108 * scale)}px; height: {round(108 * scale)}px; border-radius: {round(28 * scale)}px;
    background: #EDF7F1; display: flex; align-items: center; justify-content: center;
    font-size: {round(54 * scale)}px;
  }}
  .prod-name {{ font-size: {round(34 * scale)}px; font-weight: 800; color: #112219; }}
  .prod-brand {{ font-size: {round(24 * scale)}px; font-weight: 600; color: #64756B; margin-top: {round(4 * scale)}px; }}
  .arc-wrap {{ position: relative; width: {round(420 * scale)}px; margin: 0 auto {round(10 * scale)}px; }}
  .arc-svg {{ width: 100%; height: auto; display: block; }}
  .arc-score {{
    position: absolute; bottom: {round(6 * scale)}px; left: 0; right: 0;
    font-size: {round(82 * scale)}px; font-weight: 800; color: #112219; line-height: 1;
  }}
  .arc-score span {{ font-size: {round(30 * scale)}px; color: #7C8C83; font-weight: 700; }}
  .verdict-pill {{
    display: inline-block; padding: {round(10 * scale)}px {round(26 * scale)}px;
    background: #E6F8EE; color: #15803D; border-radius: 999px;
    font-size: {round(26 * scale)}px; font-weight: 800; margin-bottom: {round(10 * scale)}px;
  }}
  .verdict-sub {{ font-size: {round(24 * scale)}px; font-weight: 600; color: #5B6D63; }}
  .bento-grid {{ display: grid; grid-template-columns: 1fr 1fr; gap: {round(18 * scale)}px; z-index: 2; }}
  .bento {{
    border-radius: {round(32 * scale)}px; padding: {round(26 * scale)}px {round(28 * scale)}px;
  }}
  .bento.mint {{ background: #E9F7EF; }}
  .bento.sky {{ background: #E6F4FE; }}
  .bento.amber {{ background: #FEF3DC; }}
  .bk {{ font-size: {round(22 * scale)}px; font-weight: 700; color: #54665C; }}
  .bv {{ font-size: {round(40 * scale)}px; font-weight: 800; color: #102119; margin: {round(6 * scale)}px 0; }}
  .bt {{ font-size: {round(22 * scale)}px; font-weight: 700; color: #157347; }}
  .bento.sky .bt {{ color: #0369A1; }}
  .bento.amber .bt {{ color: #B45309; }}
  .pill-tabs {{
    display: flex; gap: {round(12 * scale)}px; background: #ECEBE6;
    padding: {round(8 * scale)}px; border-radius: 999px;
  }}
  .pill-tabs span {{
    flex: 1; text-align: center; padding: {round(16 * scale)}px 0; border-radius: 999px;
    font-size: {round(24 * scale)}px; font-weight: 700; color: #5F6F66;
  }}
  .pill-tabs span.active {{ background: #FFFFFF; color: #112219; box-shadow: 0 4px 12px rgba(0,0,0,0.06); }}
  .ing-card {{
    background: #FFFFFF; border-radius: {round(34 * scale)}px; padding: {round(28 * scale)}px;
  }}
  .ing-h {{ font-size: {round(28 * scale)}px; font-weight: 800; color: #112219; margin-bottom: {round(10 * scale)}px; }}
  .ing-p {{ font-size: {round(24 * scale)}px; line-height: 1.48; color: #4E5F56; font-weight: 500; }}

  /* Card 2 */
  .screen-hdr {{ font-size: {round(42 * scale)}px; font-weight: 800; color: #112219; letter-spacing: -0.02em; }}
  .cmp-pair {{ display: flex; align-items: center; gap: {round(16 * scale)}px; }}
  .cmp-card {{
    flex: 1; background: #FFFFFF; border-radius: {round(36 * scale)}px;
    padding: {round(30 * scale)}px {round(22 * scale)}px; text-align: center;
    box-shadow: 0 {round(10 * scale)}px {round(28 * scale)}px rgba(15,36,26,0.06);
  }}
  .cmp-card.good {{ border: {round(4 * scale)}px solid #22C55E; }}
  .cmp-card.bad {{ border: {round(4 * scale)}px solid #F87171; }}
  .cmp-badge {{
    display: inline-block; padding: {round(8 * scale)}px {round(18 * scale)}px;
    border-radius: 999px; font-size: {round(21 * scale)}px; font-weight: 800; margin-bottom: {round(16 * scale)}px;
  }}
  .cmp-badge.good {{ background: #DCFCE7; color: #15803D; }}
  .cmp-badge.bad {{ background: #FEE2E2; color: #B91C1C; }}
  .cmp-score {{ font-size: {round(76 * scale)}px; font-weight: 800; line-height: 1; }}
  .cmp-score.good {{ color: #15803D; }}
  .cmp-score.bad {{ color: #DC2626; }}
  .cmp-name {{ font-size: {round(25 * scale)}px; font-weight: 700; color: #16261E; margin-top: {round(12 * scale)}px; }}
  .cmp-vs {{ font-size: {round(26 * scale)}px; font-weight: 800; color: #7B8B82; }}
  .cmp-table {{
    background: #FFFFFF; border-radius: {round(36 * scale)}px;
    padding: {round(24 * scale)}px {round(30 * scale)}px;
    display: flex; flex-direction: column; gap: {round(20 * scale)}px;
  }}
  .cmp-row {{
    display: grid; grid-template-columns: 1.4fr 1fr 1fr; align-items: center;
    padding-bottom: {round(18 * scale)}px; border-bottom: 2px solid #F0EFEA;
    font-size: {round(25 * scale)}px; font-weight: 700;
  }}
  .cmp-row:last-child {{ border-bottom: none; padding-bottom: 0; }}
  .cr-lbl {{ color: #5C6D63; }}
  .cr-a {{ text-align: center; color: #15803D; font-weight: 800; }}
  .cr-b {{ text-align: center; color: #DC2626; font-weight: 800; }}
  .alert-box {{
    background: #FFF7ED; border: 2px solid #FDBA74; border-radius: {round(32 * scale)}px;
    padding: {round(26 * scale)}px; display: flex; gap: {round(20 * scale)}px; align-items: center;
  }}
  .alert-ic {{ font-size: {round(48 * scale)}px; }}
  .alert-t {{ font-size: {round(26 * scale)}px; font-weight: 800; color: #9A3412; }}
  .alert-b {{ font-size: {round(22 * scale)}px; font-weight: 600; color: #7C2D12; margin-top: {round(4 * scale)}px; line-height: 1.35; }}

  /* Card 3 */
  .allergen-bar {{
    background: #FEF2F2; border: 2px solid #FECACA; color: #991B1B;
    border-radius: {round(26 * scale)}px; padding: {round(22 * scale)}px {round(26 * scale)}px;
    font-size: {round(24 * scale)}px; font-weight: 800;
  }}
  .add-card {{
    background: #FFFFFF; border-radius: {round(36 * scale)}px; padding: {round(26 * scale)}px;
    display: flex; flex-direction: column; gap: {round(20 * scale)}px;
  }}
  .add-row {{
    display: flex; justify-content: space-between; align-items: center;
    padding-bottom: {round(18 * scale)}px; border-bottom: 2px solid #F0EFEA;
  }}
  .add-row:last-child {{ border-bottom: none; padding-bottom: 0; }}
  .e-code {{
    display: inline-block; padding: {round(8 * scale)}px {round(16 * scale)}px;
    border-radius: {round(14 * scale)}px; font-size: {round(23 * scale)}px; font-weight: 800;
    margin-right: {round(14 * scale)}px;
  }}
  .e-name {{ font-size: {round(24 * scale)}px; font-weight: 700; color: #16261E; }}
  .e-tier {{ font-size: {round(21 * scale)}px; font-weight: 800; padding: {round(8 * scale)}px {round(16 * scale)}px; border-radius: 999px; }}
  .risk-high {{ background: #FEE2E2; color: #B91C1C; }}
  .risk-mid {{ background: #FEF3C7; color: #B45309; }}
  .risk-low {{ background: #DCFCE7; color: #15803D; }}
  .guide-card {{
    background: linear-gradient(135deg, #0E2F1F 0%, #195538 100%);
    border-radius: {round(36 * scale)}px; padding: {round(32 * scale)}px; color: #FFFFFF;
  }}
  .guide-eyebrow {{ font-size: {round(20 * scale)}px; font-weight: 800; letter-spacing: 0.1em; color: #86EFAC; }}
  .guide-title {{ font-size: {round(38 * scale)}px; font-weight: 800; margin: {round(10 * scale)}px 0; }}
  .guide-body {{ font-size: {round(24 * scale)}px; line-height: 1.45; color: rgba(255,255,255,0.86); margin-bottom: {round(22 * scale)}px; }}
  .guide-pills {{ display: flex; gap: {round(12 * scale)}px; flex-wrap: wrap; }}
  .g-pill {{
    background: rgba(255,255,255,0.16); padding: {round(10 * scale)}px {round(20 * scale)}px;
    border-radius: 999px; font-size: {round(22 * scale)}px; font-weight: 700;
  }}

  /* Card 4 */
  .water-card {{
    background: #E5F3FF; border-radius: {round(36 * scale)}px; padding: {round(30 * scale)}px;
  }}
  .wc-top {{ display: flex; justify-content: space-between; align-items: center; margin-bottom: {round(22 * scale)}px; }}
  .wc-title {{ font-size: {round(32 * scale)}px; font-weight: 800; color: #0C4A6E; }}
  .wc-btn {{
    background: #0284C7; color: #FFFFFF; padding: {round(14 * scale)}px {round(26 * scale)}px;
    border-radius: 999px; font-size: {round(24 * scale)}px; font-weight: 800;
  }}
  .wc-glasses {{ display: flex; gap: {round(14 * scale)}px; }}
  .gl {{
    flex: 1; height: {round(64 * scale)}px; border-radius: {round(14 * scale)}px;
    background: rgba(2,132,199,0.16);
  }}
  .gl.full {{ background: linear-gradient(180deg, #38BDF8 0%, #0284C7 100%); }}
  .cal-card {{
    background: #FFFFFF; border-radius: {round(36 * scale)}px; padding: {round(30 * scale)}px;
    display: flex; align-items: center; gap: {round(28 * scale)}px;
    box-shadow: 0 {round(10 * scale)}px {round(28 * scale)}px rgba(15,36,26,0.05);
  }}
  .cal-ring {{
    width: {round(210 * scale)}px; height: {round(210 * scale)}px; border-radius: 50%; flex-shrink: 0;
    background: conic-gradient(#16A34A 0% 71%, #E5E7EB 71% 100%);
    display: flex; align-items: center; justify-content: center;
  }}
  .cal-inner {{
    width: {round(166 * scale)}px; height: {round(166 * scale)}px; border-radius: 50%;
    background: #FFFFFF; display: flex; flex-direction: column; align-items: center; justify-content: center;
  }}
  .cal-num {{ font-size: {round(44 * scale)}px; font-weight: 800; color: #112219; line-height: 1; }}
  .cal-unit {{ font-size: {round(22 * scale)}px; font-weight: 700; color: #6B7C72; margin-top: {round(4 * scale)}px; }}
  .cal-sub {{ font-size: {round(24 * scale)}px; font-weight: 700; color: #64756B; }}
  .cal-goal {{ font-size: {round(34 * scale)}px; font-weight: 800; color: #112219; margin: {round(4 * scale)}px 0 {round(16 * scale)}px; }}
  .macro-pills {{ display: flex; flex-wrap: wrap; gap: {round(10 * scale)}px; }}
  .mp {{ padding: {round(8 * scale)}px {round(16 * scale)}px; border-radius: 999px; font-size: {round(21 * scale)}px; font-weight: 800; }}
  .mp.p {{ background: #EEF2FF; color: #4338CA; }}
  .mp.k {{ background: #FEF3C7; color: #B45309; }}
  .mp.y {{ background: #FCE7F3; color: #BE185D; }}
  .meal-card {{
    background: #FFFFFF; border-radius: {round(34 * scale)}px; padding: {round(26 * scale)}px;
    display: flex; align-items: center; gap: {round(22 * scale)}px;
  }}
  .meal-pic {{
    width: {round(108 * scale)}px; height: {round(108 * scale)}px; border-radius: {round(26 * scale)}px;
    background: #ECFDF5; display: flex; align-items: center; justify-content: center; font-size: {round(54 * scale)}px;
  }}
  .meal-txt {{ flex: 1; }}
  .meal-name {{ font-size: {round(27 * scale)}px; font-weight: 800; color: #112219; }}
  .meal-meta {{ font-size: {round(22 * scale)}px; font-weight: 600; color: #64756B; margin-top: {round(6 * scale)}px; }}
  .meal-kcal {{ font-size: {round(28 * scale)}px; font-weight: 800; color: #15803D; }}

  /* Card 5 — Home Screen + Widget */
  .home-screen {{
    height: 100%;
    background: linear-gradient(180deg, #0D1B22 0%, #152E2B 55%, #0F201B 100%);
    padding: {round(94 * scale)}px {round(44 * scale)}px {round(36 * scale)}px;
    display: flex; flex-direction: column; gap: {round(28 * scale)}px;
  }}
  .hs-time {{
    text-align: center; font-size: {round(68 * scale)}px; font-weight: 800;
    color: rgba(255,255,255,0.92); letter-spacing: -0.02em;
  }}
  .nl-widget {{
    background: linear-gradient(135deg, #0B2619 0%, #13422C 50%, #1C6B46 100%);
    border: 2px solid rgba(255,255,255,0.18);
    border-radius: {round(48 * scale)}px;
    padding: {round(34 * scale)}px;
    box-shadow: 0 {round(24 * scale)}px {round(60 * scale)}px rgba(0,0,0,0.45);
  }}
  .w-hdr {{ display: flex; justify-content: space-between; align-items: center; }}
  .w-eye {{ font-size: {round(22 * scale)}px; font-weight: 800; letter-spacing: 0.12em; color: rgba(255,255,255,0.62); }}
  .w-pill {{
    background: rgba(255,255,255,0.16); color: #FFFFFF;
    padding: {round(6 * scale)}px {round(18 * scale)}px; border-radius: 999px;
    font-size: {round(22 * scale)}px; font-weight: 800;
  }}
  .w-kcal {{ font-size: {round(68 * scale)}px; font-weight: 800; color: #FFFFFF; margin: {round(8 * scale)}px 0 {round(20 * scale)}px; }}
  .w-kcal span {{ font-size: {round(28 * scale)}px; color: rgba(255,255,255,0.72); font-weight: 700; }}
  .w-glass {{
    background: rgba(255,255,255,0.10); border: 2px solid rgba(255,255,255,0.12);
    border-radius: {round(28 * scale)}px; padding: {round(22 * scale)}px {round(24 * scale)}px;
    display: flex; flex-direction: column; gap: {round(14 * scale)}px;
    margin-bottom: {round(24 * scale)}px;
  }}
  .w-wrow, .w-mrow {{ display: flex; align-items: center; gap: {round(16 * scale)}px; }}
  .w-wtxt {{ font-size: {round(24 * scale)}px; font-weight: 800; color: #E0F2FE; white-space: nowrap; }}
  .w-mrow span {{ width: {round(92 * scale)}px; font-size: {round(21 * scale)}px; font-weight: 700; color: rgba(255,255,255,0.84); }}
  .w-track {{ flex: 1; height: {round(14 * scale)}px; background: rgba(255,255,255,0.16); border-radius: 999px; overflow: hidden; }}
  .w-track.sm {{ height: {round(10 * scale)}px; }}
  .w-fill {{ height: 100%; border-radius: 999px; }}
  .w-fill.water {{ background: #38BDF8; }}
  .w-fill.p {{ background: #818CF8; }}
  .w-fill.k {{ background: #FBBF24; }}
  .w-fill.y {{ background: #F472B6; }}
  .w-btns {{ display: flex; gap: {round(18 * scale)}px; }}
  .w-btn {{
    flex: 1; text-align: center; padding: {round(22 * scale)}px 0; border-radius: 999px;
    font-size: {round(28 * scale)}px; font-weight: 800;
  }}
  .w-btn.scan {{ background: #F2FBF6; color: #0F2E1E; }}
  .w-btn.water {{ background: #D6EEFF; color: #0C4A6E; box-shadow: 0 0 0 {round(6 * scale)}px rgba(56,189,248,0.45); }}
  .w-callout {{
    text-align: center; font-size: {round(24 * scale)}px; font-weight: 800; color: #7DD3FC;
  }}
  .wf-box {{
    background: rgba(255,255,255,0.08); border: 2px solid rgba(255,255,255,0.12);
    border-radius: {round(32 * scale)}px; padding: {round(26 * scale)}px {round(30 * scale)}px;
    color: #FFFFFF; display: flex; flex-direction: column; gap: {round(14 * scale)}px;
  }}
  .wf-title {{ font-size: {round(28 * scale)}px; font-weight: 800; margin-bottom: {round(4 * scale)}px; }}
  .wf-item {{ font-size: {round(24 * scale)}px; font-weight: 600; color: rgba(255,255,255,0.88); display: flex; gap: {round(14 * scale)}px; }}
  .wf-item span {{ color: #4ADE80; font-weight: 800; }}
</style>
</head>
<body>
  <div class="canvas">
    <div class="eyebrow">{c['eyebrow']}</div>
    <div class="headline">{c['title']}</div>
    <div class="sub">{c['sub']}</div>
    <div class="phone">
      <div class="phone-inner">
        <div class="notch"></div>
        {screen}
      </div>
    </div>
  </div>
</body>
</html>"""


def main() -> None:
    targets = [
        ("ios_6_5", 1242, 2688),
        ("play", 1080, 1920),
    ]
    cards = [
        ("c1", "01_hp_score.png"),
        ("c2", "02_compare_counterfeit.png"),
        ("c3", "03_additives_guide.png"),
        ("c4", "04_meals_water.png"),
        ("c5", "05_home_widget.png"),
    ]
    with sync_playwright() as p:
        browser = p.chromium.launch()
        for lang in ("tr", "en"):
            for target_name, w, h in targets:
                out_dir = OUT_ROOT / lang / target_name
                out_dir.mkdir(parents=True, exist_ok=True)
                page = browser.new_page(viewport={"width": w, "height": h}, device_scale_factor=1)
                for key, filename in cards:
                    page.set_content(build_html(lang, key, w, h), wait_until="load")
                    page.screenshot(path=str(out_dir / filename))
                page.close()
                print(f"Rendered {lang}/{target_name} ({len(cards)} PNGs)")
        browser.close()


if __name__ == "__main__":
    main()
