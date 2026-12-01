# -*- coding: utf-8 -*-
"""ELIOT SOUND MASTER V6.2: integrity, word-timestamp tempo review and guarded retakes."""
from __future__ import annotations
import argparse,hashlib,json,pathlib,subprocess,sys,zipfile,html,os,shutil,tempfile,compileall,re
ROOT=pathlib.Path(__file__).resolve().parent
V5=ROOT/'CORE_V5'/'ELIOT_SOUND_V5_UNIFIED'
ACT=ROOT/'HISTORY'/'NEW10_ACTING_PHONETICS_V1'
TEM=ROOT/'MODULES'/'TEMPO_GUARD_V1'
EVID=ROOT/'EVIDENCE'/'NEW10_ACTING'
REVIEW=ROOT/'EVIDENCE'/'ELIOT_NEW10_ACTING_MY_REVIEW.json'
KHALD=ROOT/'EVIDENCE'/'KHALD35_CAUSAL'/'ELIOT_KHALD35_CAUSAL_V1'
OUT=ROOT/'RUN_OUTPUT'
class Hold(RuntimeError):pass
def sha(p):
 h=hashlib.sha256()
 with pathlib.Path(p).open('rb') as f:
  for b in iter(lambda:f.read(1<<20),b''):h.update(b)
 return h.hexdigest()
def load(p):return json.loads(pathlib.Path(p).read_text(encoding='utf-8-sig'))
def run(cmd):
 print('RUN',*[str(x) for x in cmd],flush=True)
 r=subprocess.run([str(x) for x in cmd],cwd=str(ROOT),check=False)
 if r.returncode:raise Hold('SUBPROCESS_FAILED_'+str(r.returncode)+' '+' '.join(map(str,cmd)))
def verify_master():
 m=load(ROOT/'MASTER_SHA256.json')
 if 'OPEN_ELIOT_SOUND_MASTER_REVIEW.html' in m or 'START_ELIOT_MASTER.cmd' in m:
  raise Hold('MASTER_MANIFEST_INCLUDES_RUNTIME_OUTPUT_OR_LAUNCHER')
 for rel,d in m.items():
  p=ROOT/rel
  if '..' in pathlib.PurePosixPath(rel).parts or not p.is_file() or p.is_symlink() or sha(p)!=d:raise Hold('MASTER_PACKAGE_SHA_DRIFT '+rel)
 return len(m)

def verify_launcher():
 p=ROOT/'START_ELIOT_MASTER.cmd'
 if not p.is_file() or p.is_symlink():raise Hold('ELIOT_LAUNCHER_MISSING_OR_LINK')
 s=p.read_text(encoding='utf-8-sig')
 if not re.search(r'call\s+"%BGVOICE_UPDATER%"\s+--eliot-sound-master\s+"%~dp0"',s,re.I):
  raise Hold('ELIOT_LAUNCHER_AUTO_UPDATE_NOT_INTEGRATED')
 for token in ('--selftest','OFFLINE SELFTEST','SAFE_HOLD_OR_STOP'):
  if token not in s:raise Hold('ELIOT_LAUNCHER_REQUIRED_GATE_MISSING '+token)
 return 1
def verify_v5():
 v1src=(V5/'LEGACY'/'V1'/'RUN_ELIOT_TEN_CHARACTERS.py').read_text(encoding='utf-8-sig')
 v2src=(V5/'LEGACY'/'V2'/'RUN_ELIOT_TEN_CHARACTERS.py').read_text(encoding='utf-8-sig')
 if 'prompt_wav_path' not in v1src or 'prompt_text' not in v1src or 'prompt_wav_path' not in v2src or 'prompt_text' not in v2src:raise Hold('V5_TRUE_HIFI_IMPLEMENTATION_NOT_FOUND')
 m=load(V5/'BUNDLED_SOURCE_SHA256.json')
 if len(m)<20:raise Hold('V5_MANIFEST_TOO_SMALL')
 for rel,d in m.items():
  p=V5/rel
  if '..' in pathlib.PurePosixPath(rel).parts or not p.is_file() or p.is_symlink() or sha(p)!=d:raise Hold('V5_PIN_DRIFT '+rel)
 v41=load(V5/'LEGACY'/'V41'/'PINNED_COMPONENTS.json')
 for rel,d in v41.items():
  if sha(V5/'LEGACY'/'V41'/rel)!=d:raise Hold('V41_PIN_DRIFT '+rel)
 return len(m)
def verify_acting():
 m=load(ACT/'PACKAGE_INPUT_SHA256.json')
 for rel,d in m.items():
  p=ACT/rel
  if not p.is_file() or p.is_symlink() or sha(p)!=d:raise Hold('ACTING_PIN_DRIFT '+rel)
 return len(m)
def verify_evidence():
 z=EVID/'FROZEN_RUN_PLAN.json';st=load(z)
 if st.get('schema')!='ELIOT_NEW10_ACTING_PHONETICS_V1_LOCKED' or len(st.get('plan',[]))!=18:raise Hold('FROZEN_PLAN_SCHEMA_OR_COUNT')
 if set(st['sources'])!={'OH80325','OH80338','OH80870','OH81736','OH85857','OH86174','OH86185','OH86187','OH89882','OH94242'}:raise Hold('SOURCE_ID_SET_DRIFT')
 if any(j['id'] in ('OH80325','OH86187') for j in st['plan']):raise Hold('PROTECTED_ID_HAS_NEW_CANDIDATE')
 for sid,src in st['sources'].items():
  en=EVID/'EN_ORIGINALS'/(sid+'_EN.wav');ru=EVID/'PRIOR_BASELINE'/(sid+'__ELIOT_BASE_RU.wav')
  if not en.is_file() or sha(en)!=src['en_hash']:raise Hold('EN_SOURCE_SHA_DRIFT '+sid)
  if not ru.is_file() or sha(ru)!=src['ru_hash']:raise Hold('RU_BASELINE_SHA_DRIFT '+sid)
 jobs={j['id']+'__'+j['variant']:j for j in st['plan']}
 for key,j in jobs.items():
  w=EVID/'CANDIDATES'/(key+'.wav');r=EVID/'RECEIPTS'/(key+'.json')
  if not w.is_file() or not r.is_file():raise Hold('CANDIDATE_OR_RECEIPT_MISSING '+key)
  rec=load(r)
  if sha(w)!=rec.get('sha256') or rec.get('name')!=key:raise Hold('CANDIDATE_SHA_DRIFT '+key)
  if rec.get('english_reference_sha256')!=st['sources'][j['id']]['en_hash']:raise Hold('CANDIDATE_EN_REFERENCE_DRIFT '+key)
 qa=load(EVID/'QA'/'ASR_CPU_QA_REPORT.json')
 expected={k:load(EVID/'RECEIPTS'/(k+'.json'))['sha256'] for k in jobs}
 if qa.get('input_wav_shas')!=expected:raise Hold('ASR_INPUT_SHA_MAP_DRIFT')
 review=load(REVIEW)
 if review.get('schema')!='ELIOT_NEW10_ACTING_PHONETICS_HUMAN_REVIEW_V1':raise Hold('HUMAN_REVIEW_SCHEMA_DRIFT')
 if set(review.get('ratings',{}))!=set(jobs):raise Hold('HUMAN_REVIEW_KEYS_NOT_18')
 return st,review,qa

def verify_khald35():
 kcode=(KHALD/'RUN_KHALD35_CAUSAL.py').read_text(encoding='utf-8-sig')
 if 'prompt_wav_path' not in kcode or 'prompt_text' not in kcode:raise Hold('KHALD35_TRUE_HIFI_SOURCE_NOT_FOUND')
 plan=load(KHALD/'PLAN_KHALD35.json')
 if plan.get('schema')!='ELIOT_KHALD35_CAUSAL_V1':raise Hold('KHALD35_PLAN_SCHEMA_DRIFT')
 pm=load(KHALD/'PACKAGE_SHA256.json')
 for rel,d in pm.items():
  if '__pycache__' in pathlib.PurePosixPath(rel).parts:continue
  p=KHALD/rel
  if not p.is_file() or sha(p)!=d:raise Hold('KHALD35_PACKAGE_PIN_DRIFT '+rel)
 for rel,d in plan['source_sha256'].items():
  p=KHALD/rel
  if not p.is_file() or sha(p)!=d:raise Hold('KHALD35_SOURCE_SHA_DRIFT '+rel)
 review=load(ROOT/'EVIDENCE'/'KHALD35_MY_BLIND_REVIEW.json')
 if review.get('schema')!='ELIOT_KHALD35_BLIND_HUMAN_REVIEW_V1':raise Hold('KHALD35_REVIEW_SCHEMA_DRIFT')
 c=review['ratings']['C']
 if [c.get(k) for k in ('voice','stress','acting','clarity','accent')]!=[5,5,5,4,5]:raise Hold('KHALD35_C_REVIEW_DRIFT')
 if any(review['ratings'][k].get('voice') is not None for k in ('A','B','D','E','F')):raise Hold('KHALD35_UNRATED_VARIANTS_CHANGED')
 # Verify the preserved Shtorm V3.1 history package independently.
 v31=ROOT/'HISTORY'/'V3_1_SHTORM_REPAIR'/'ELIOT_SOUND_V3_1_SHTORM_REPAIR'
 v31m=load(v31/'PACKAGE_SHA256.json')
 for rel,d in v31m.items():
  p=v31/rel
  if not p.is_file() or sha(p)!=d:raise Hold('SHTORM_V31_PACKAGE_PIN_DRIFT '+rel)
 return review

def verify_review_assets():
 page=ROOT/'OPEN_ELIOT_SOUND_MASTER_REVIEW.html'
 if not page.is_file():raise Hold('REVIEW_HTML_MISSING')
 source=page.read_text(encoding='utf-8-sig')
 tags=re.findall(r'<audio\b[^>]*>',source,re.I)
 refs=re.findall(r"\bsrc=['\"]([^'\"]+)['\"]",' '.join(tags),re.I)
 if not refs:raise Hold('REVIEW_AUDIO_TAGS_MISSING')
 for ref in refs:
  if ref.startswith(('http:','https:','file:','/')):raise Hold('REVIEW_AUDIO_PATH_NOT_RELATIVE '+ref)
  asset=(ROOT/ref).resolve()
  if ROOT.resolve() not in asset.parents or not asset.is_file():raise Hold('REVIEW_AUDIO_ASSET_MISSING '+ref)
 if len(re.findall(r"preload=['\"]metadata['\"]",' '.join(tags),re.I))!=len(tags):
  raise Hold('REVIEW_AUDIO_PRELOAD_METADATA_MISSING')
 return len(refs)

def compile_sources():
 old_runner=(ACT/'RUN_ELIOT_ACTING_PHONETICS_V1.py').read_text(encoding='utf-8-sig')
 if 'prompt_wav_path' in old_runner or 'prompt_text' in old_runner:raise Hold('NEW10_MODE_AUDIT_SOURCE_CHANGED_REVIEW_REQUIRED')
 files=[V5/'ELIOT_SOUND_V5.py',V5/'FALLBACK_ONE.py',V5/'SFX_V5.py',ACT/'RUN_ELIOT_ACTING_PHONETICS_V1.py',ACT/'RUN_ELIOT_ACTING_ASR_CPU.py',ACT/'TEST_OFFLINE_GUARDS.py',TEM/'AUDIT_ELIOT_TEMPO_V1.py',KHALD/'RUN_KHALD35_CAUSAL.py',KHALD/'test_offline.py',ROOT/'RUN_TARGETED_RETAKES_V1.py',ROOT/'RUN_TARGETED_ASR_CPU.py',ROOT/'RUN_TARGETED_TEMPO_QA.py',ROOT/'RUN_EN_REFERENCE_ASR_CPU.py',ROOT/'RUN_RUACCENT_TARGETED_CPU.py',ROOT/'RUN_TEMPO_WORD_TIMESTAMPS_CPU.py',ROOT/'RUN_TEMPO_GUARD_V2.py']
 for p in files:
  compile(p.read_text(encoding='utf-8-sig'),str(p),'exec')
 return len(files)
def selftest():
 nm=verify_master();nlauncher=verify_launcher();n5=verify_v5();na=verify_acting();st,rev,qa=verify_evidence();kh=verify_khald35();nassets=verify_review_assets();nc=compile_sources()
 run([sys.executable,ACT/'RUN_ELIOT_ACTING_PHONETICS_V1.py','--selftest'])
 run([sys.executable,ACT/'TEST_OFFLINE_GUARDS.py'])
 run([sys.executable,ROOT/'RUN_TARGETED_RETAKES_V1.py','--selftest'])
 run([sys.executable,ROOT/'RUN_RUACCENT_TARGETED_CPU.py','--selftest'])
 run([sys.executable,ROOT/'RUN_TEMPO_WORD_TIMESTAMPS_CPU.py','--selftest'])
 run([sys.executable,ROOT/'RUN_TEMPO_GUARD_V2.py','--selftest'])
 assert len(st['plan'])==18 and len(rev['ratings'])==18 and len(qa['rows'])==18
 print('MASTER_SELFTEST_PASS','MASTER_FILES',nm,'LAUNCHER_AUTO_UPDATE',nlauncher,'V5_PINNED',n5,'ACTING_INPUTS',na,'PYTHON_MODULES',nc,'NEW10_WAVS',18,'REVIEW_RATINGS',18,'ASR_ROWS',18,'KHALD35_C_RATING',kh['ratings']['C'],'REVIEW_AUDIO_ASSETS',nassets,'TEMPO_GUARD_V2_WORD_TIMING_READY')
 return 0

def run_tempo():
 # Word-level timestamps are produced by the existing local faster-whisper CPU environment.
 # No CUDA, downloads, synthesis or WAV writes are permitted in this stage.
 asrpy=os.environ.get('ELIOT_ASR_PY','').strip()
 if not asrpy or not pathlib.Path(asrpy).is_file():raise Hold('ELIOT_ASR_PY_NOT_SET_OR_MISSING_NO_DOWNLOAD')
 run([asrpy,ROOT/'RUN_TEMPO_WORD_TIMESTAMPS_CPU.py'])
 run([sys.executable,ROOT/'RUN_TEMPO_GUARD_V2.py'])
 return 0

def build_review():
 st,review,qa=verify_evidence();tempo_path=OUT/'QA_TEMPO'/'ELIOT_TEMPO_AUDIT_V2.json'
 if not tempo_path.is_file():raise Hold('TEMPO_V2_REPORT_MISSING_RUN_READ_ONLY_AUDIT')
 tempo=load(tempo_path)
 if tempo.get('schema')!='ELIOT_TEMPO_AUDIT_V2':raise Hold('TEMPO_V2_SCHEMA_INVALID')
 tmap={(r['id'],r['variant']):r for r in tempo['rows']}
 asr={r['id']:r for r in qa['rows']};ratings=review['ratings']
 esc=lambda s:html.escape(str(s),quote=True)
 def fmt(v):
  return '—' if v is None else f'{float(v):.2f}'
 def tempo_html(tr):
  if not tr:return 'Word-timing evidence unavailable; manual review required.'
  parts=[]
  if tr.get('baseline_total_duration_excluded'):
   parts.append(f"Предыдущий WAV: {fmt(tr.get('baseline_file_duration_s'))} с; хвост тишины {fmt(tr.get('baseline_trailing_silence_s'))} с — исключён из сравнения темпа.")
  else:
   parts.append(f"Предыдущий WAV: {fmt(tr.get('baseline_file_duration_s'))} с; хвост тишины {fmt(tr.get('baseline_trailing_silence_s'))} с.")
  parts.append(f"Новый WAV: {fmt(tr.get('candidate_file_duration_s'))} с; его хвост тишины {fmt(tr.get('candidate_trailing_silence_s'))} с.")
  if tr.get('candidate_speech_span_s') is not None and tr.get('baseline_speech_span_s') is not None:
   parts.append(f"Речевой интервал по ASR+VAD: {fmt(tr.get('candidate_speech_span_s'))} с против {fmt(tr.get('baseline_speech_span_s'))} с.")
  if tr.get('articulation_rate_change_pct') is not None:
   parts.append(f"Оценка темпа артикуляции: {fmt(tr.get('candidate_articulation_syllables_per_s'))} слога/с против {fmt(tr.get('baseline_articulation_syllables_per_s'))}; изменение {fmt(tr.get('articulation_rate_change_pct'))}%.")
  else:
   parts.append('Скорость артикуляции не вычислена: недостаточно надёжных временных меток слов.')
  parts.append('Флаг: '+str(tr.get('flag','MANUAL_REVIEW'))+'.')
  return ' '.join(parts)
 out=[];out += ["<!doctype html><html lang='ru'><meta charset='utf-8'><meta name='viewport' content='width=device-width,initial-scale=1'><title>ELIOT SOUND MASTER V6.2 Review</title>",
 "<style>body{font:15px/1.5 system-ui,Arial;background:#101923;color:#e9eef5;max-width:1150px;margin:auto;padding:22px}section{border:1px solid #526176;border-radius:12px;padding:16px;margin:18px 0}audio{display:block;width:100%;margin:6px 0}small{color:#b5c4d6}.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(260px,1fr));gap:12px}.card{background:#182434;border-radius:9px;padding:10px}.warn{color:#ffca83}.good{color:#9fe0ae}table{border-collapse:collapse;width:100%}td,th{border-bottom:1px solid #42516a;padding:5px;text-align:left;font-size:13px}</style>",
 "<h1>ЭЛИОТ ЗВУК V6.2 — единое прослушивание</h1><p><b>Исправление Tempo Guard:</b> общая длина WAV больше не используется как скорость речи. ASR+VAD word timestamps оценивают речевой интервал и длительность слов; длинная конечная тишина показывается отдельно и исключается. Временные метки — оценка, не forced alignment; решение остаётся за человеком. Аудиоплееры загружают metadata, чтобы показывать длительность без предварительной загрузки всего WAV.</p><p>Порядок: английский оригинал → прежний русский baseline → A/B/C. Все 18 кандидатов и оценки сохранены. Предыдущие A/B исторически были reference-only; true Hi-Fi восстанавливается в новых целевых retakes. ASR/темп не дают автоматического PASS.</p>"]
 for sid in ['OH80325','OH81736','OH86185','OH94242','OH89882','OH86174','OH80338','OH85857','OH86187','OH80870']:
  src=st['sources'][sid];out.append(f"<section><h2>{esc(sid)} · {esc(src['character'])}</h2><p><b>Исходный текст:</b> {esc(src['game_text'])}</p><div class='grid'>")
  en=f"EVIDENCE/NEW10_ACTING/EN_ORIGINALS/{sid}_EN.wav";base=f"EVIDENCE/NEW10_ACTING/PRIOR_BASELINE/{sid}__ELIOT_BASE_RU.wav"
  out.append(f"<div class='card'><b>EN original</b><audio controls preload='metadata' src='{en}'></audio></div>")
  out.append(f"<div class='card'><b>Prior Russian Hi-Fi baseline</b><audio controls preload='metadata' src='{base}'></audio></div>")
  for j in [x for x in st['plan'] if x['id']==sid]:
   key=sid+'__'+j['variant'];rp=ratings[key];tr=tmap.get((sid,j['variant']),{});ar=asr.get(key,{})
   wav=f"EVIDENCE/NEW10_ACTING/CANDIDATES/{key}.wav"
   scores=' · '.join(f"{k} {rp.get(k,'—')}/5" for k in ['voice','acting','stress','clarity','accent'])
   tempo_text=tempo_html(tr)
   out.append(f"<div class='card'><b>{esc(j['variant'])}</b><audio controls preload='metadata' src='{wav}'></audio><small>{esc(scores)}</small><p>{esc(rp.get('comment',''))}</p><small>ASR: {esc(ar.get('asr_hypothesis',''))}</small><p class='warn'>{esc(tempo_text)}</p></div>")
  out.append('</div></section>')
 khreview=load(ROOT/'EVIDENCE'/'KHALD35_MY_BLIND_REVIEW.json')['ratings']['C']
 khparts=["<section><h2>Халид · KHALD35 — отдельный причинный эксперимент</h2><p>В архиве есть английский оригинал, прежний V2 Hi-Fi и Shtorm V3.1. В слепой проверке оценён только C, который по SHA совпадает с историческим V2. A/B/D/E/F не оценены; четыре новых кандидата подтверждены Windows-консолью, но их аудиоархив пока не загружен.</p>"]
 for label,file in [('EN original','KHALD35_EN.wav'),('V2 Hi-Fi','KHALD35_V2.wav'),('Shtorm V3.1','KHALD35_SHTORM.wav')]:
  khparts.append(f"<div class='card'><b>{label}</b><audio controls preload='metadata' src='EVIDENCE/KHALD35_CAUSAL/ELIOT_KHALD35_CAUSAL_V1/INPUT/{file}'></audio></div>")
 khparts.append(f"<p>Вариант C (BASE_ACUTE / совпадает с V2): voice {khreview['voice']}/5 · stress {khreview['stress']}/5 · acting {khreview['acting']}/5 · clarity {khreview['clarity']}/5 · accent {khreview['accent']}/5. Замечание: нет оригинального смешка; конечное «м» в «злым» кажется слишком звонким.</p><p><a href='EVIDENCE/KHALD35_CAUSAL/ELIOT_KHALD35_CAUSAL_V1/OPEN_3_EXISTING_REVIEW.html'>Прослушать три исторических записи</a> · <a href='EVIDENCE/KHALD35_REVIEW_CHECKPOINT_RU_20261201.md'>Причинный checkpoint Халида</a> · <a href='EVIDENCE/KHALD35_CAUSAL/KHALD35_CONSOLE_AND_REVIEW_RESULT_RU.md'>Windows run + SHA result</a></p></section>")
 out.append(''.join(khparts))
 out.append("<section><h2>Текущий вывод</h2><p>Защищённые 5/5: OH80325 и OH86187. Лучший управляемый пример: OH94242 B. Reference-only A 5/5: OH81736, OH89882, OH86174. OH80338 A предпочтительнее B/C по голосу. Адресные доработки: OH86185, OH85857, OH80870.</p><p>Не ускорять WAV. Не менять орфографию ради произношения. Shtorm — диагностика, Hi-Fi — основа. Общая длительность файла не считается скоростью речи; проверяются временные метки слов и паузы.</p><p><a href='DOCS/ELIOT_SOUND_MASTER_V6_CANONICAL_PLAN_RU.md'>Канонический план V6.2</a> · <a href='DOCS/ELIOT_MODEL_REGISTRY_V6.json'>Реестр моделей</a> · <a href='DOCS/TARGETED_RETAKES_PLAN_V1.json'>План 8 точечных дублей</a></p></section></html>")
 path=ROOT/'OPEN_ELIOT_SOUND_MASTER_REVIEW.html';path.write_text(''.join(out),encoding='utf-8')
 print('MASTER_REVIEW_READY_V6_2',path,'AUDIO_PRELOAD_METADATA','TEMPO_WORD_TIMING')
 return 0

def v5_review():
 run([sys.executable,V5/'ELIOT_SOUND_V5.py','--review'])
 return 0

def targeted_preflight():
 run([sys.executable,ROOT/'RUN_TARGETED_RETAKES_V1.py','--preflight']);return 0

def targeted_run():
 run([sys.executable,ROOT/'RUN_TARGETED_RETAKES_V1.py','--run'])
 run([sys.executable,ROOT/'RUN_TARGETED_TEMPO_QA.py'])
 return 0

def main():
 p=argparse.ArgumentParser();g=p.add_mutually_exclusive_group(required=True)
 for n in ['selftest','audit','v5-review','retake-preflight','run-retakes','status']:g.add_argument('--'+n,action='store_true')
 a=p.parse_args()
 if a.selftest:selftest()
 elif a.audit:
  verify_master();verify_v5();verify_acting();verify_evidence();verify_khald35();run_tempo();build_review()
 elif a.v5_review:
  verify_master();verify_v5();verify_khald35();v5_review()
 elif a.retake_preflight:
  verify_master();verify_v5();verify_khald35();targeted_preflight()
 elif a.run_retakes:
  verify_master();verify_v5();verify_khald35();targeted_run()
 elif a.status:
  verify_master();verify_v5();kh=verify_khald35();st,rev,qa=verify_evidence()
  tp=pathlib.Path.home()/'Documents'/'BG_VOICE_RU'/'FULL_PRODUCTION'/'ELIOT_SOUND'/'MASTER_V6'/'TARGETED_RETAKES_V1_1'/'EN_REFERENCE_TRANSCRIPTS_VERIFIED.json'
  prompt_verified=False
  if tp.is_file():
   td=load(tp);prompt_verified=all(td.get('sources',{}).get(sid,{}).get('verified') is True for sid in ('OH86185','OH85857','OH80870'))
  rp=pathlib.Path.home()/'Documents'/'BG_VOICE_RU'/'FULL_PRODUCTION'/'ELIOT_SOUND'/'MASTER_V6'/'TARGETED_RETAKES_V1_1'/'RU_PRONUNCIATION_VERIFIED.json'
  ru_verified=False
  if rp.is_file():
   rd=load(rp);ru_verified=all(rd.get('sources',{}).get(sid,{}).get('verified') is True for sid in ('OH86185','OH85857','OH80870'))
  print(json.dumps({'schema':'ELIOT_SOUND_MASTER_V6_2_STATUS','v5_core':'included_sha_verified','new10_candidates':len(st['plan']),'human_ratings':len(rev['ratings']),'asr_rows':len(qa['rows']),'prior_new10_mode':'REFERENCE_ONLY_A_AND_B_STYLE_PROMPT; NOT_TRUE_HIFI','protected_good_ids':['OH80325','OH86187'],'next_targets':['OH86185','OH85857','OH80870'],'true_hifi_en_prompts_verified':prompt_verified,'ru_pronunciation_verified':ru_verified,'khald35_c_review':kh['ratings']['C'],'khald35_other_variants':'UNRATED','game_modified':False,'new_model_trained':False},ensure_ascii=False,indent=2))
 return 0
if __name__=='__main__':
 try:sys.exit(main())
 except Hold as e:print('SAFE_HOLD',str(e),flush=True);sys.exit(2)
 except Exception as e:print('STOP_UNEXPECTED',type(e).__name__,str(e)[:500],flush=True);sys.exit(3)
