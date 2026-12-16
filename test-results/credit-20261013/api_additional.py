import json, re, textwrap, time, uuid, hmac, hashlib, plistlib, urllib.request, urllib.error, csv
from pathlib import Path
ROOT=Path('/Volumes/TP-1TB/WorspacePlus/IslaProject/Isla-Reader'); OUT=ROOT/'test-results/credit-20261013'
def triple(s): return textwrap.dedent(s).strip('\n')
def tpl(s, values):
 for k,v in values.items(): s=s.replace('\\('+k+')',str(v))
 if '\\(' in s: raise ValueError('unresolved swift interpolation')
 return s
read=(ROOT/'Isla Reader/Utils/ReadingAIService.swift').read_text();summary=(ROOT/'Isla Reader/Utils/AISummaryService.swift').read_text();skim=(ROOT/'Isla Reader/Utils/SkimmingModeService.swift').read_text()
p=plistlib.load(open(ROOT/'build/Build/Products/Debug-iphonesimulator/LanRead.app/Info.plist','rb'));n=str(uuid.uuid4());t=int(time.time());cid=p['SecureServerClientID'];secret=p['SecureServerClientSecret'];base=p['SecureServerBaseURL'].replace('\\/','/')
payload={'client_id':cid,'nonce':n,'timestamp':t,'signature':hmac.new(secret.encode(),f'{cid}.{n}.{t}'.encode(),hashlib.sha256).hexdigest()}
req=urllib.request.Request(base+'/v1/keys/ai',data=json.dumps(payload).encode(),headers={'Content-Type':'application/json'})
config=json.load(urllib.request.urlopen(req,timeout=30)); assert config['model']=='qwen3.5-flash'
results=[]
def call(case,feature,prompt,max_tokens,temp,system=None):
 messages=([{'role':'system','content':system}] if system else [])+[{'role':'user','content':prompt}]
 body={'model':config['model'],'messages':messages,'temperature':temp,'max_tokens':max_tokens,'enable_thinking':False}
 req=urllib.request.Request(config['api_endpoint']+'/chat/completions',data=json.dumps(body,ensure_ascii=False).encode(),headers={'Content-Type':'application/json','Authorization':'Bearer '+config['api_key']})
 start=time.monotonic();row={'case':case,'feature':feature,'test_layer':'source-equivalent API replay, not iOS UI','prompt_chars':len(prompt),'max_tokens':max_tokens,'timestamp_utc':time.strftime('%Y-%m-%dT%H:%M:%SZ',time.gmtime())}
 try:
  with urllib.request.urlopen(req,timeout=65) as response: data=json.load(response);row['status']=response.status
  choice=data['choices'][0];row.update(usage=data.get('usage',{}),model=data.get('model'),request_id=data.get('id'),finish_reason=choice.get('finish_reason'),output=choice['message']['content'])
  row['cost_cny_catalog']=(row['usage'].get('prompt_tokens',0)*0.2+row['usage'].get('completion_tokens',0)*2)/1e6
  if feature=='skimming':
   try: parsed=json.loads(re.sub(r'^```(?:json)?\s*|\s*```$','',row['output'].strip()));row['json_valid']=True;row['required_keys_present']=all(k in parsed for k in ['chapterTitle','readingGoal','structure','keySentences','keywords','inspectionQuestions','aiNarrative','estimatedMinutes'])
   except Exception:row['json_valid']=False
 except Exception as e: row.update(status='error',error=str(e))
 row['latency_seconds']=round(time.monotonic()-start,2);results.append(row);(OUT/'api-replay-additional-results.json').write_text(json.dumps(results,ensure_ascii=False,indent=2));print(json.dumps({k:v for k,v in row.items() if k!='output'},ensure_ascii=False),flush=True)
 return row.get('output','')
short='Reading a difficult book is easier when the reader separates observation from interpretation. First, identify the question the author is trying to answer. Then map the claims and the evidence that supports each one. A vivid example can explain a mechanism, but it cannot by itself establish how often that mechanism occurs. Keep a short note of uncertainties and return to them after reading the next section.'
long=('阅读复杂材料时，读者应区分事实、推断与价值判断。先找出作者试图回答的问题，再记录论点与证据之间的关系。单个生动案例可以解释机制，但不能证明该机制出现的频率。比较两种解释时，应检查样本选择、测量方法和反例。阅读速度不是唯一目标，能否复述论证并指出尚未解决的问题更加重要。\n'*40)

import zipfile,xml.etree.ElementTree as ET
z=zipfile.ZipFile(ROOT/'Isla Reader/SampleBooks/LanRead_Getting_Started_Multilingual.epub')
from html.parser import HTMLParser
class TextParser(HTMLParser):
 def __init__(self): super().__init__();self.parts=[]
 def handle_data(self,data):
  if data.strip():self.parts.append(data.strip())
x=TextParser();x.feed(z.read('OEBPS/text/en.xhtml').decode());content='\n'.join(x.parts)
section=read.split('    func translate(')[1];template=triple(re.search(r'let prompt = """(.*?)"""',section,re.S).group(1))
call('bundled_guide_english_full','translate',tpl(template,{'languageName':'中文','text':content}),480,.35,'You are an assistant embedded in an eBook reader. Keep answers concise and reader-friendly.')
probe=triple(re.search(r'private func checkModelKnowledge.*?let prompt = """(.*?)"""',summary,re.S).group(1))
call('summary_unknown_probe_retry','summary_probe',tpl(probe,{'title':'LanRead Credit QA 2026 - Evidence and Reading','normalizeTitle(book.displayAuthor)':'LanRead QA'}),8,0)
probe=triple(re.search(r'private func checkModelKnowledge.*?let prompt = """(.*?)"""',skim,re.S).group(1))
call('skimming_unknown_probe_retry','skimming_probe',tpl(probe,{'normalizedBookTitle':'LanRead Credit QA 2026 - Evidence and Reading','normalizedAuthor':'LanRead QA','normalizedChapterTitle':'Evidence 1','chapter.order':1}),8,0)
