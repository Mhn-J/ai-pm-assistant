// 临时脚本：测试候选资讯源地址（跑完即删）
const UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Safari/537.36';
const tests = [
  ['36kr-feed', 'https://36kr.com/feed'],
  ['36kr-feed-slash', 'https://36kr.com/feed/'],
  ['36kr-ai', 'https://36kr.com/feed/ai'],
  ['36kr-rsshub', 'https://rsshub.app/36kr/newsflashes'],
  ['jiqizhixin-rss', 'https://www.jiqizhixin.com/rss'],
  ['jiqizhixin-feed', 'https://www.jiqizhixin.com/feed'],
  ['huxiu-0', 'https://www.huxiu.com/rss/0.xml'],
  ['huxiu-rsshub', 'https://rsshub.app/huxiu/article'],
  ['tmtpost', 'https://www.tmtpost.com/rss.xml'],
  ['zhidx', 'https://zhidx.com/feed'],
  ['leiphone', 'https://www.leiphone.com/feed'],
  ['aibase', 'https://www.aibase.com/zh/rss'],
];
for (const [name, url] of tests) {
  try {
    const ctrl = new AbortController();
    const t = setTimeout(() => ctrl.abort(), 15000);
    const res = await fetch(url, { headers: { 'User-Agent': UA }, signal: ctrl.signal });
    clearTimeout(t);
    const text = await res.text();
    const looksFeed = /<(rss|feed)|\?xml/i.test(text.slice(0, 600));
    const items = (text.match(/<item|<entry/g) || []).length;
    console.log(`${name}: HTTP ${res.status} len=${text.length} feed=${looksFeed} items~=${items} head=${JSON.stringify(text.slice(0, 90))}`);
  } catch (e) {
    console.log(`${name}: FAIL ${e.message}`);
  }
}
