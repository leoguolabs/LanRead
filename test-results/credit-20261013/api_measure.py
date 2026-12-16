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
 row['latency_seconds']=round(time.monotonic()-start,2);results.append(row);(OUT/'api-replay-results.json').write_text(json.dumps(results,ensure_ascii=False,indent=2));print(json.dumps({k:v for k,v in row.items() if k!='output'},ensure_ascii=False),flush=True)
 return row.get('output','')
short='Reading a difficult book is easier when the reader separates observation from interpretation. First, identify the question the author is trying to answer. Then map the claims and the evidence that supports each one. A vivid example can explain a mechanism, but it cannot by itself establish how often that mechanism occurs. Keep a short note of uncertainties and return to them after reading the next section.'
long=('阅读复杂材料时，读者应区分事实、推断与价值判断。先找出作者试图回答的问题，再记录论点与证据之间的关系。单个生动案例可以解释机制，但不能证明该机制出现的频率。比较两种解释时，应检查样本选择、测量方法和反例。阅读速度不是唯一目标，能否复述论证并指出尚未解决的问题更加重要。\n'*40)
for kind,temp,cap in [('translate',.35,480),('explain',.5,520),('ask',.45,620)]:
 section=read.split('    func '+kind+'(')[1];template=triple(re.search(r'let prompt = """(.*?)"""',section,re.S).group(1))
 for name,text,language in [('short_en_to_zh',short,'中文'),('long_zh_to_en',long,'English')]:
  prompt=tpl(template,{'languageName':language,'text':text,'question':'Why does one example fail to establish the frequency of a mechanism?'})
  call(name,kind,prompt,cap,temp,'You are an assistant embedded in an eBook reader. Keep answers concise and reader-friendly.')
# Summary prompts use the exact localized requirements and exact policy text from Swift.
loc={k:json.loads('"'+v+'"') for k,v in re.findall(r'^"([^"]+)"\s*=\s*"((?:\\.|[^"\\])*)";', (ROOT/'Isla Reader/zh-Hans.lproj/Localizable.strings').read_text(),re.M)}
probe=triple(re.search(r'private func checkModelKnowledge.*?let prompt = """(.*?)"""',summary,re.S).group(1))
policies=re.findall(r'contextPolicy = """(.*?)"""',summary,re.S)
for name,title,author in [('known','Pride and Prejudice','Jane Austen'),('unknown','LanRead Credit QA 2026 - Evidence and Reading','LanRead QA')]:
 answer=call('summary_'+name+'_probe','summary_probe',tpl(probe,{'title':title,'normalizeTitle(book.displayAuthor)':author}),8,0)
 known=answer.strip().upper().startswith('YES'); policy=triple(policies[0 if known else 2]); info=f'{loc["ai.summary.book_name"]} {title}\n{loc["ai.summary.author"]} {author}\n{loc["ai.summary.chapter_count"]} 6'
 parts=[loc['ai.summary.book.prompt.title'],loc['ai.summary.book.prompt.book_info']+'\n'+info,'Context Policy:\n'+policy]
 if not known:
  parts += ['Table of Contents (cleaned):\n'+'\n'.join(f'{i+1}. Evidence {i+1}' for i in range(6)),loc['ai.summary.book.prompt.content_excerpt']+'\n'+'\n\n'.join(f'【Evidence {i+1}】\n'+long[:500]+'...' for i in range(6))]
 parts += ['\n'.join(loc['ai.summary.book.prompt.'+k] for k in ['requirements','requirement1','requirement2','requirement3'])+'\n\n'+'\n'.join(loc['ai.summary.book.prompt.'+k] for k in ['format','format1','format2','language'])]
 call('summary_'+name,'summary','\n\n'.join(parts),2000,.7)
probe=triple(re.search(r'private func checkModelKnowledge.*?let prompt = """(.*?)"""',skim,re.S).group(1));section=skim.split('private func buildPrompt(book:')[1].split('private func cleanAndCompressText')[0];policies=re.findall(r'contextPolicy = """(.*?)"""',section,re.S);template=triple(re.search(r'return """(.*?)"""',section,re.S).group(1))
for name,title,author,chapter,content in [('known','Pride and Prejudice','Jane Austen','Chapter 1',short),('unknown_short','LanRead Credit QA 2026 - Evidence and Reading','LanRead QA','Evidence 1',short),('unknown_long','LanRead Credit QA 2026 - Evidence and Reading','LanRead QA','Evidence 2',long*5)]:
 answer=call('skimming_'+name+'_probe','skimming_probe',tpl(probe,{'normalizedBookTitle':title,'normalizedAuthor':author,'normalizedChapterTitle':chapter,'chapter.order':1}),8,0)
 known=answer.strip().upper().startswith('YES');policy=triple(policies[0 if known else 1]);content_section='CHAPTER CONTENT:\nNot provided (knowledge-first path).' if known else 'CHAPTER CONTENT START\n'+content+'\nCHAPTER CONTENT END'
 prompt=tpl(template,{'book.title':title,'chapter.title':chapter,'chapter.order':1,'contextPolicy':policy,'language':'简体中文','chapterContentSection':content_section});call('skimming_'+name,'skimming',prompt,1200,.4)
print('TOTAL_CNY',sum(r.get('cost_cny_catalog',0) for r in results),flush=True)
