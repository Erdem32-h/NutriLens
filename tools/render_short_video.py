"""Generate ready-to-post 9:16 (1080x1920, 30fps H.264 MP4) faceless short videos
for TikTok, Instagram Reels and YouTube Shorts using Playwright + FFmpeg.

Usage:
    python tools/render_short_video.py
"""
from __future__ import annotations

import asyncio
import base64
import shutil
import subprocess
import tempfile
import time
from pathlib import Path
import edge_tts
from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[1]
FONTS_DIR = ROOT / "assets" / "fonts"
OUT_DIR = ROOT / "marketing" / "shorts"
VOICE_TR = "tr-TR-AhmetNeural"


def _font_css() -> str:
    blocks = []
    for name, weight in [
        ("Medium", 500),
        ("SemiBold", 600),
        ("Bold", 700),
        ("ExtraBold", 800),
    ]:
        ttf = FONTS_DIR / f"PlusJakartaSans-{name}.ttf"
        if ttf.exists():
            b64 = base64.b64encode(ttf.read_bytes()).decode("ascii")
            blocks.append(
                f"@font-face {{ font-family: 'Plus Jakarta Sans'; font-weight: {weight}; "
                f"src: url(data:font/ttf;base64,{b64}) format('truetype'); }}"
            )
    return "\n".join(blocks)


def _base_page(title: str, scenes_html: str, total_sec: float) -> str:
    return f"""<!DOCTYPE html>
<html lang="tr">
<head>
<meta charset="UTF-8">
<title>{title}</title>
<style>
  {_font_css()}
  * {{ margin: 0; padding: 0; box-sizing: border-box; }}
  html, body {{
    width: 1080px; height: 1920px; overflow: hidden;
    font-family: 'Plus Jakarta Sans', -apple-system, sans-serif;
    background: linear-gradient(160deg, #071911 0%, #0E3121 50%, #175036 100%);
    color: #FFFFFF;
  }}
  .stage {{
    width: 1080px; height: 1920px; position: relative; overflow: hidden;
  }}
  .progress {{
    position: absolute; top: 44px; left: 60px; right: 60px; height: 8px;
    background: rgba(255,255,255,0.16); border-radius: 999px; overflow: hidden; z-index: 50;
  }}
  .progress-bar {{
    height: 100%; width: 0%; background: #7CE8AF; border-radius: 999px;
    animation: prog {total_sec}s linear forwards;
  }}
  @keyframes prog {{ from {{ width: 0%; }} to {{ width: 100%; }} }}

  .brand-top {{
    position: absolute; top: 82px; left: 64px; right: 64px;
    display: flex; justify-content: space-between; align-items: center; z-index: 40;
  }}
  .brand-pill {{
    background: rgba(255,255,255,0.12); border: 2px solid rgba(255,255,255,0.18);
    padding: 12px 26px; border-radius: 999px; font-size: 26px; font-weight: 800;
    letter-spacing: 0.04em;
  }}
  .brand-pill span {{ color: #7CE8AF; }}
  .source-tag {{
    font-size: 22px; font-weight: 700; color: rgba(255,255,255,0.68);
  }}

  .scene {{
    position: absolute; inset: 0;
    padding: 200px 68px 140px;
    display: flex; flex-direction: column; justify-content: center; align-items: center;
    opacity: 0; transform: translateY(28px);
  }}
  .eyebrow {{
    font-size: 26px; font-weight: 800; letter-spacing: 0.14em; color: #7CE8AF;
    text-transform: uppercase; margin-bottom: 24px; text-align: center;
  }}
  .big-h {{
    font-size: 82px; font-weight: 800; line-height: 1.08; letter-spacing: -0.03em;
    text-align: center; margin-bottom: 28px;
  }}
  .big-h span {{ color: #7CE8AF; }}
  .big-h .warn {{ color: #FCA5A5; }}
  .sub-p {{
    font-size: 34px; font-weight: 600; line-height: 1.4;
    color: rgba(255,255,255,0.8); text-align: center; max-width: 880px;
  }}

  .card {{
    width: 100%; background: rgba(255,255,255,0.96); color: #102119;
    border-radius: 44px; padding: 42px;
    box-shadow: 0 30px 80px rgba(0,0,0,0.38);
  }}
  .vs-grid {{ display: grid; grid-template-columns: 1fr 1fr; gap: 24px; width: 100%; }}
  .vs-box {{
    background: #FFFFFF; color: #102119; border-radius: 40px;
    padding: 38px 28px; text-align: center;
    box-shadow: 0 24px 60px rgba(0,0,0,0.32);
  }}
  .vs-box.good {{ border: 6px solid #22C55E; }}
  .vs-box.bad {{ border: 6px solid #F87171; }}
  .pill {{
    display: inline-block; padding: 10px 22px; border-radius: 999px;
    font-size: 24px; font-weight: 800; margin-bottom: 18px;
  }}
  .pill.good {{ background: #DCFCE7; color: #15803D; }}
  .pill.bad {{ background: #FEE2E2; color: #B91C1C; }}
  .score {{ font-size: 112px; font-weight: 800; line-height: 1; }}
  .score.good {{ color: #15803D; }}
  .score.bad {{ color: #DC2626; }}
  .pname {{ font-size: 30px; font-weight: 800; margin-top: 16px; color: #112219; }}

  .cmp-row {{
    display: grid; grid-template-columns: 1.4fr 1fr 1fr; align-items: center;
    padding: 26px 0; border-bottom: 2px solid #ECEBE6;
    font-size: 32px; font-weight: 800;
  }}
  .cmp-row:last-child {{ border-bottom: none; padding-bottom: 0; }}
  .cmp-row .lbl {{ color: #54665C; font-weight: 700; }}
  .cmp-row .g {{ text-align: center; color: #15803D; }}
  .cmp-row .r {{ text-align: center; color: #DC2626; }}

  .e-item {{
    display: flex; justify-content: space-between; align-items: center;
    padding: 28px 0; border-bottom: 2px solid #ECEBE6;
  }}
  .e-item:last-child {{ border-bottom: none; padding-bottom: 0; }}
  .ecode {{
    display: inline-block; padding: 10px 22px; border-radius: 16px;
    font-size: 32px; font-weight: 800; margin-right: 18px;
  }}
  .ename {{ font-size: 30px; font-weight: 700; color: #102119; }}
  .etier {{ padding: 10px 22px; border-radius: 999px; font-size: 24px; font-weight: 800; }}
  .rh {{ background: #FEE2E2; color: #B91C1C; }}
  .rm {{ background: #FEF3C7; color: #B45309; }}
  .rl {{ background: #DCFCE7; color: #15803D; }}

  .cta-box {{
    background: #F2FBF6; color: #0F2E1E; border-radius: 44px;
    padding: 46px 42px; text-align: center; width: 100%;
    box-shadow: 0 28px 70px rgba(0,0,0,0.36);
  }}
  .cta-h {{ font-size: 56px; font-weight: 800; line-height: 1.12; margin-bottom: 18px; }}
  .cta-sub {{ font-size: 30px; font-weight: 700; color: #157347; margin-bottom: 28px; }}
  .cta-btn {{
    display: inline-block; background: #0E7A3B; color: #FFFFFF;
    padding: 22px 46px; border-radius: 999px; font-size: 32px; font-weight: 800;
  }}
  .disclaimer {{
    position: absolute; bottom: 56px; left: 64px; right: 64px;
    text-align: center; font-size: 22px; font-weight: 600; color: rgba(255,255,255,0.56);
  }}

  /* 4-beat timeline (14s total): S1 0-3s, S2 3-7s, S3 7-11s, S4 11-14s */
  .s1 {{ animation: show1 14s ease forwards; }}
  .s2 {{ animation: show2 14s ease forwards; }}
  .s3 {{ animation: show3 14s ease forwards; }}
  .s4 {{ animation: show4 14s ease forwards; }}

  @keyframes show1 {{
    0% {{ opacity: 0; transform: translateY(30px); }}
    4% {{ opacity: 1; transform: translateY(0); }}
    19% {{ opacity: 1; transform: translateY(0); }}
    22% {{ opacity: 0; transform: translateY(-24px); }}
    100% {{ opacity: 0; }}
  }}
  @keyframes show2 {{
    0%, 21% {{ opacity: 0; transform: translateY(30px); }}
    25% {{ opacity: 1; transform: translateY(0); }}
    48% {{ opacity: 1; transform: translateY(0); }}
    51% {{ opacity: 0; transform: translateY(-24px); }}
    100% {{ opacity: 0; }}
  }}
  @keyframes show3 {{
    0%, 50% {{ opacity: 0; transform: translateY(30px); }}
    54% {{ opacity: 1; transform: translateY(0); }}
    76% {{ opacity: 1; transform: translateY(0); }}
    79% {{ opacity: 0; transform: translateY(-24px); }}
    100% {{ opacity: 0; }}
  }}
  @keyframes show4 {{
    0%, 78% {{ opacity: 0; transform: translateY(30px); }}
    82% {{ opacity: 1; transform: translateY(0); }}
    100% {{ opacity: 1; transform: translateY(0); }}
  }}
</style>
</head>
<body>
  <div class="stage">
    <div class="progress"><div class="progress-bar"></div></div>
    <div class="brand-top">
      <div class="brand-pill">Nutri<span>Lens</span></div>
      <div class="source-tag">Veriye Dayalı Etiket Analizi</div>
    </div>
    {scenes_html}
    <div class="disclaimer">Örnek besin verileri · Bilgilendirme amaçlıdır</div>
  </div>
</body>
</html>"""


VIDEO_1_SCENES = """
<div class="scene s1">
  <div class="eyebrow">MARKET RAFI KIYASI</div>
  <div class="big-h">Aynı raftaki iki ürün:<br><span>Hangisi daha temiz?</span></div>
  <div class="sub-p">Ön yüzdeki vaatlere değil, arka etiketteki gerçek verilere bakalım.</div>
</div>

<div class="scene s2">
  <div class="eyebrow">0–100 SAĞLIK PUANI (HP SCORE)</div>
  <div class="vs-grid">
    <div class="vs-box good">
      <div class="pill good">Daha Temiz</div>
      <div class="score good">84</div>
      <div class="pname">Sade Bademli Bar</div>
    </div>
    <div class="vs-box bad">
      <div class="pill bad">Yüksek Risk</div>
      <div class="score bad">29</div>
      <div class="pname">Çikolatalı Gofret</div>
    </div>
  </div>
</div>

<div class="scene s3">
  <div class="eyebrow">PUAN FARKININ SEBEBİ</div>
  <div class="card">
    <div class="cmp-row"><span class="lbl">Şeker (100g)</span><span class="g">6.5 g</span><span class="r">38.2 g</span></div>
    <div class="cmp-row"><span class="lbl">Katkı (E Kodu)</span><span class="g">0 adet</span><span class="r">5 adet</span></div>
    <div class="cmp-row"><span class="lbl">İşlenmişlik</span><span class="g">NOVA 2</span><span class="r">NOVA 4</span></div>
    <div class="cmp-row"><span class="lbl">Protein</span><span class="g">11.4 g</span><span class="r">4.1 g</span></div>
  </div>
</div>

<div class="scene s4">
  <div class="cta-box">
    <div class="cta-h">Barkodu okut,<br>gerçek puanını gör.</div>
    <div class="cta-sub">Ücretsiz · App Store & Google Play</div>
    <div class="cta-btn">NutriLens İndir</div>
  </div>
</div>
"""

VIDEO_2_SCENES = """
<div class="scene s1">
  <div class="eyebrow">E-KODU ÇÖZÜMLEME</div>
  <div class="big-h">Arka etiketteki<br><span>E kodlarını</span> tek tek aratma.</div>
  <div class="sub-p">Barkodu okuttuğun anda her katkı maddesinin risk düzeyi ekranda.</div>
</div>

<div class="scene s2">
  <div class="eyebrow">ANLIK KATKI ANALİZİ</div>
  <div class="card">
    <div class="e-item">
      <div><span class="ecode rh">E621</span><span class="ename">Monosodyum Glutamat</span></div>
      <span class="etier rh">Yüksek Risk</span>
    </div>
    <div class="e-item">
      <div><span class="ecode rm">E471</span><span class="ename">Mono/Digliserit</span></div>
      <span class="etier rm">Orta Risk</span>
    </div>
    <div class="e-item">
      <div><span class="ecode rl">E322</span><span class="ename">Ayçiçek Lesitini</span></div>
      <span class="etier rl">Düşük Risk</span>
    </div>
  </div>
</div>

<div class="scene s3">
  <div class="eyebrow">TÜRKİYE'YE ÖZEL KONTROL</div>
  <div class="big-h">Taklit & Tağşiş<br><span class="warn">otomatik kontrol.</span></div>
  <div class="sub-p">Tarım ve Orman Bakanlığı resmi listeleriyle eşleşen kayıtlar tarama ekranında anında gösterilir.</div>
</div>

<div class="scene s4">
  <div class="cta-box">
    <div class="cta-h">2 saniyede tara,<br>bilinçli seç.</div>
    <div class="cta-sub">Barkod · Kalori · +1 Su Widget'ı</div>
    <div class="cta-btn">NutriLens · Ücretsiz</div>
  </div>
</div>
"""


VIDEO_1_VOICE = [
    (0.15, "Aynı raftaki iki ürün: hangisi gerçekten daha temiz?"),
    (3.15, "Bademli bar seksen dört puan alırken, çikolatalı gofret yirmi dokuzda kalıyor."),
    (7.15, "Sebebi net: otuz sekiz gram şeker, beş katkı maddesi ve NOVA dört işlenmişlik."),
    (11.15, "Barkodu okut, gerçek puanını gör. NutriLens ücretsiz."),
]

VIDEO_2_VOICE = [
    (0.15, "Arka etiketteki E kodlarını tek tek aratmak zorunda değilsin."),
    (3.15, "Barkodu okuttuğun anda yüksek, orta ve düşük riskli katkılar tek ekranda."),
    (7.15, "Üstelik Tarım Bakanlığı taklit ve tağşiş listesi otomatik kontrol edilir."),
    (11.15, "İki saniyede tara, bilinçli seç. NutriLens ücretsiz."),
]


async def _synth_segments(
    segments: list[tuple[float, str]], tmp_path: Path
) -> list[tuple[float, Path]]:
    out: list[tuple[float, Path]] = []
    for idx, (start_sec, text) in enumerate(segments):
        mp3_path = tmp_path / f"vo_{idx}.mp3"
        comm = edge_tts.Communicate(text=text, voice=VOICE_TR, rate="+10%")
        await comm.save(str(mp3_path))
        out.append((start_sec, mp3_path))
    return out


def _build_audio_mix(
    segments: list[tuple[float, Path]],
    duration_sec: float,
    out_m4a: Path,
) -> None:
    """Mixes timed Turkish voiceover segments with subtle soft scene-transition
    chimes at 3s, 7s, 11s into a clean 48kHz stereo AAC track."""
    cmd = ["ffmpeg", "-y"]
    for _, path in segments:
        cmd.extend(["-i", str(path)])

    # Generate subtle soft transition chimes at 3.0s, 7.0s, 11.0s
    chime_times = [3.0, 7.0, 11.0]
    filter_parts: list[str] = []
    mix_labels: list[str] = []

    for i, (start_sec, _) in enumerate(segments):
        delay_ms = int(round(start_sec * 1000))
        lbl = f"v{i}"
        filter_parts.append(
            f"[{i}:a]aformat=sample_rates=48000:channel_layouts=stereo,"
            f"adelay={delay_ms}|{delay_ms},volume=1.15[{lbl}]"
        )
        mix_labels.append(f"[{lbl}]")

    for j, t_sec in enumerate(chime_times):
        delay_ms = int(round(t_sec * 1000))
        lbl = f"c{j}"
        # Soft 140ms sine pluck (660 Hz) with exponential decay, very gentle volume
        filter_parts.append(
            f"aevalsrc=0.12*sin(2*PI*660*t)*exp(-22*t):s=48000:d=0.18,"
            f"aformat=sample_rates=48000:channel_layouts=stereo,"
            f"adelay={delay_ms}|{delay_ms}[{lbl}]"
        )
        mix_labels.append(f"[{lbl}]")

    n_inputs = len(mix_labels)
    filter_parts.append(
        "".join(mix_labels)
        + f"amix=inputs={n_inputs}:duration=longest:normalize=0,"
        f"apad=whole_dur={duration_sec:.2f},atrim=0:{duration_sec:.2f},"
        f"alimiter=limit=0.95[aout]"
    )

    cmd.extend(
        [
            "-filter_complex",
            ";".join(filter_parts),
            "-map",
            "[aout]",
            "-c:a",
            "aac",
            "-b:a",
            "160k",
            str(out_m4a),
        ]
    )
    subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def render_video(
    name: str,
    scenes_html: str,
    voice_segments: list[tuple[float, str]],
    duration_sec: float = 14.0,
) -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    out_mp4 = OUT_DIR / f"{name}.mp4"
    preview_png = OUT_DIR / f"{name}_preview.png"

    with tempfile.TemporaryDirectory() as tmp:
        tmp_path = Path(tmp)
        html_file = tmp_path / f"{name}.html"
        html_file.write_text(_base_page(name, scenes_html, duration_sec), encoding="utf-8")

        vo_files = asyncio.run(_synth_segments(voice_segments, tmp_path))
        audio_m4a = tmp_path / f"{name}.m4a"
        _build_audio_mix(vo_files, duration_sec, audio_m4a)

        with sync_playwright() as p:
            browser = p.chromium.launch()
            context = browser.new_context(
                viewport={"width": 1080, "height": 1920},
                record_video_dir=str(tmp_path),
                record_video_size={"width": 1080, "height": 1920},
            )
            page = context.new_page()
            page.goto(html_file.as_uri(), wait_until="load")
            time.sleep(5.0)
            page.screenshot(path=str(preview_png))
            time.sleep(max(0.5, duration_sec - 5.0 + 0.4))
            video = page.video
            context.close()
            browser.close()
            raw_webm = Path(video.path())

        subprocess.run(
            [
                "ffmpeg",
                "-y",
                "-i",
                str(raw_webm),
                "-i",
                str(audio_m4a),
                "-t",
                f"{duration_sec:.1f}",
                "-map",
                "0:v:0",
                "-map",
                "1:a:0",
                "-c:v",
                "libx264",
                "-pix_fmt",
                "yuv420p",
                "-r",
                "30",
                "-crf",
                "20",
                "-c:a",
                "aac",
                "-b:a",
                "160k",
                "-movflags",
                "+faststart",
                "-shortest",
                str(out_mp4),
            ],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
    size_kb = out_mp4.stat().st_size // 1024
    print(f"Rendered {out_mp4.name} with Turkish voiceover + SFX ({size_kb} KB)")


def main() -> None:
    if not shutil.which("ffmpeg"):
        raise RuntimeError("ffmpeg not found in PATH")
    render_video("01_raf_kiyasi", VIDEO_1_SCENES, VIDEO_1_VOICE, 14.0)
    render_video("02_ekodu_kontrol", VIDEO_2_SCENES, VIDEO_2_VOICE, 14.0)


if __name__ == "__main__":
    main()
