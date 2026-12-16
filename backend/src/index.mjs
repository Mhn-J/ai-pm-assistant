// ============================================================
// 每日资讯抓取 + 英文自动翻译
// 运行环境：GitHub Actions 定时任务（或任意可执行 Node 的环境）
// 环境变量：
//   SUPABASE_URL          必填，Supabase 项目地址
//   SUPABASE_SERVICE_KEY  必填，Supabase service_role key（仅存于云端密钥，勿提交）
//   DEEPSEEK_API_KEY      可选，大模型翻译密钥（质量更高、成本极低）
//   TRANSLATE_PROVIDER    可选：auto | deepseek | mymemory | none
//   DRY_RUN               可选：=1 时不连接数据库，仅抓取并打印结果（本地验证用）
// ============================================================
import Parser from 'rss-parser';
import { createClient } from '@supabase/supabase-js';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const feedsFile = path.join(__dirname, '..', 'feeds.json');

const SUPABASE_URL = process.env.SUPABASE_URL;
const SUPABASE_SERVICE_KEY = process.env.SUPABASE_SERVICE_KEY;
const DEEPSEEK_API_KEY = process.env.DEEPSEEK_API_KEY || '';
const TRANSLATE_PROVIDER = process.env.TRANSLATE_PROVIDER || 'auto';

const HAN = /[\u4e00-\u9fa5]/;

const stripHtml = (s) =>
  String(s || '')
    .replace(/<[^>]*>/g, ' ')
    .replace(/\s+/g, ' ')
    .trim();

const CATEGORY_RULES = [
  [/融资|收购|并购|IPO|上市|亿美元|千万美元|融资额|投资/i, '融资并购'],
  [/开源|GitHub|代码库|开源模型|权重/i, '开源动态'],
  [/政策|监管|法案|法规|备案|合规|安全审查|隐私/i, '政策监管'],
  [/论文|研究|基准测试|benchmark|arXiv|数据集/i, '论文热点'],
  [/评测|体验|试用|实测|对比/i, '工具评测'],
  [/发布|上线|推出|更新|公测|内测|launch/i, '产品发布'],
];

// 通用源（非 AI 专属）的相关性过滤关键词
const AI_KEYWORDS = [
  /人工智能/, /大模型/, /gpt/i, /claude/i, /openai/i, /gemini/i, /智能体/,
  /agent/i, /机器人/, /芯片/, /算力/, /aigc/i, /生成式/, /多模态/, /提示词/,
  /机器学习/, /深度学习/, /llm/i, /自动驾驶/, /具身智能/, /文心/, /通义/,
  /豆包/, /kimi/i, /可灵/, /sora/i, /midjourney/i, /cursor/i, /copilot/i, /智能/,
];

const isAiRelevant = (text) => AI_KEYWORDS.some((re) => re.test(text || ''));

const detectLang = (text) => (HAN.test(text || '') ? 'zh' : 'en');

function categorize(title, fallback) {
  for (const [re, cat] of CATEGORY_RULES) if (re.test(title)) return cat;
  return fallback || '行业动态';
}

function toDate(item) {
  const d = new Date(item.isoDate || item.pubDate || Date.now());
  return Number.isNaN(d.getTime()) ? new Date() : d;
}

async function translateWithDeepseek(texts) {
  const res = await fetch('https://api.deepseek.com/chat/completions', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${DEEPSEEK_API_KEY}`,
    },
    signal: AbortSignal.timeout(60000),
    body: JSON.stringify({
      model: 'deepseek-chat',
      temperature: 0.3,
      messages: [
        {
          role: 'system',
          content:
            '你是专业的 AI 科技资讯翻译。把用户给出的 JSON 数组里每项的 title 和 summary 翻译成简体中文，保持原 JSON 结构与字段名，只输出 JSON，不要任何解释。',
        },
        {
          role: 'user',
          content: JSON.stringify(
            texts.map((t) => ({
              id: t.id,
              title: t.title,
              summary: (t.summary || '').slice(0, 600),
            })),
          ),
        },
      ],
    }),
  });
  if (!res.ok) throw new Error(`deepseek http ${res.status}`);
  const data = await res.json();
  const content = data.choices?.[0]?.message?.content || '';
  const m = content.match(/\[[\s\S]*\]/);
  const parsed = JSON.parse(m ? m[0] : content);
  return new Map(parsed.map((x) => [x.id, x]));
}

async function translateWithGoogle(texts) {
  const out = new Map();
  for (const t of texts) {
    try {
      const q = `${t.title}\n|||\n${(t.summary || '').slice(0, 500)}`;
      const url = `https://translate.googleapis.com/translate_a/single?client=gtx&sl=en&tl=zh-CN&dt=t&q=${encodeURIComponent(q)}`;
      const res = await fetch(url, { signal: AbortSignal.timeout(15000) });
      if (!res.ok) continue;
      const data = await res.json();
      const translated = (data?.[0] || []).map((x) => x?.[0] ?? '').join('');
      const [titleZh, summaryZh] = translated.split('|||');
      if (titleZh && titleZh.trim()) {
        out.set(t.id, { title: titleZh.trim(), summary: (summaryZh || '').trim() });
      }
    } catch {
      // 单条失败不影响整体
    }
  }
  return out;
}

async function translateWithMyMemory(texts) {
  const out = new Map();
  for (const t of texts) {
    try {
      const q = `${t.title}\n|||\n${(t.summary || '').slice(0, 300)}`;
      const url = `https://api.mymemory.translated.net/get?q=${encodeURIComponent(q)}&langpair=en|zh-CN`;
      const res = await fetch(url, {
        headers: { 'User-Agent': 'ai-pm-news-fetcher/1.0' },
        signal: AbortSignal.timeout(15000),
      });
      if (!res.ok) continue;
      const data = await res.json();
      const translated = data?.responseData?.translatedText || '';
      const [titleZh, summaryZh] = translated.split('|||');
      if (titleZh) out.set(t.id, { title: titleZh.trim(), summary: (summaryZh || '').trim() });
    } catch {
      // 单条失败不影响整体
    }
  }
  return out;
}

async function translateFullTextGoogle(text) {
  const out = [];
  for (let i = 0; i < text.length; i += 4500) {
    const chunk = text.slice(i, i + 4500);
    const url = 'https://translate.googleapis.com/translate_a/single?client=gtx&sl=en&tl=zh-CN&dt=t';
    const res = await fetch(url, {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      body: 'q=' + encodeURIComponent(chunk),
      signal: AbortSignal.timeout(30000),
    });
    if (!res.ok) throw new Error(`HTTP ${res.status}`);
    const data = await res.json();
    const t = (data?.[0] || []).map((x) => x?.[0] ?? '').join('');
    if (!t.trim()) throw new Error('空译文');
    out.push(t);
  }
  return out.join('\n');
}

async function main() {
  const DRY_RUN = process.env.DRY_RUN === '1';
  if ((!SUPABASE_URL || !SUPABASE_SERVICE_KEY) && !DRY_RUN) {
    console.error('缺少 SUPABASE_URL / SUPABASE_SERVICE_KEY 环境变量');
    process.exit(1);
  }
  const supabase = DRY_RUN
    ? null
    : createClient(SUPABASE_URL, SUPABASE_SERVICE_KEY, {
        auth: { persistSession: false },
      });
  const parser = new Parser({
    timeout: 20000,
    headers: { 'User-Agent': 'Mozilla/5.0 (compatible; ai-pm-news-fetcher/1.0)' },
  });
  const { feeds } = JSON.parse(fs.readFileSync(feedsFile, 'utf8'));

  const items = [];
  const failed = [];
  for (const feed of feeds) {
    let list = null;
    let lastError = null;
    // 网络抖动时重试一次
    for (let attempt = 1; attempt <= 2; attempt++) {
      try {
        const parsed = await parser.parseURL(feed.url);
        list = (parsed.items || []).map((it) => ({ ...it, feed }));
        break;
      } catch (e) {
        lastError = e;
        if (attempt < 2) await new Promise((r) => setTimeout(r, 1500));
      }
    }
    if (list) {
      const items2 = list
        .map((it) => ({ ...it, feed }))
        .filter((it) => {
          if (feed.filter !== 'ai') return true;
          return isAiRelevant(`${it.title || ''} ${it.contentSnippet || ''}`);
        });
      items.push(...items2);
      console.log(`[ok] ${feed.source}: ${items2.length} 条${list.length !== items2.length ? `（过滤 ${list.length - items2.length} 条无关）` : ''}`);
    } else {
      failed.push(`${feed.source}: ${lastError?.message}`);
      console.warn(`[fail] ${feed.source}: ${lastError?.message}`);
    }
  }

  // 按链接去重
  const seen = new Set();
  const uniq = [];
  for (const it of items) {
    const link = (it.link || '').trim();
    if (!link || seen.has(link)) continue;
    seen.add(link);
    uniq.push(it);
  }

  // 只保留最近 3 天
  const cutoff = Date.now() - 3 * 24 * 3600 * 1000;
  const fresh = uniq.filter((it) => toDate(it).getTime() > cutoff);

  // 翻译英文条目
  const enItems = fresh.filter((it) => detectLang(it.title) === 'en');
  let translatedMap = new Map();
  if (enItems.length > 0) {
    const provider =
      TRANSLATE_PROVIDER === 'auto'
        ? DEEPSEEK_API_KEY
          ? 'deepseek'
          : 'google'
        : TRANSLATE_PROVIDER;
    if (provider === 'none') {
      console.log('[翻译] 已关闭');
    } else {
      try {
        const payload = enItems.map((it, i) => ({
          id: i,
          title: it.title,
          summary: it.contentSnippet || it.summary || '',
        }));
        if (provider === 'deepseek') {
          translatedMap = await translateWithDeepseek(payload);
        } else if (provider === 'google') {
          translatedMap = await translateWithGoogle(payload);
        } else {
          translatedMap = await translateWithMyMemory(payload);
        }
        // 免费引擎补漏：未翻译成功的条目用另一引擎再试
        if (provider !== 'deepseek' && translatedMap.size < payload.length) {
          const missing = payload.filter((p) => !translatedMap.has(p.id));
          const extra =
            provider === 'google'
              ? await translateWithMyMemory(missing)
              : await translateWithGoogle(missing);
          for (const [k, v] of extra) translatedMap.set(k, v);
        }
        console.log(`[翻译] ${provider}: ${translatedMap.size}/${payload.length} 条`);
      } catch (e) {
        console.warn(`[翻译失败] ${provider}: ${e.message}，英文条目将保留原文`);
      }
    }
  }

  const rows = fresh.map((it) => {
    const en = enItems.indexOf(it);
    const zh = en >= 0 ? translatedMap.get(en) : null;
    const title = (it.title || '').slice(0, 300);
    const summary = (it.contentSnippet || it.summary || '').slice(0, 800);
    const rawFull = it['content:encoded'] || it['content'] || it.content || '';
    const fullText =
      typeof rawFull === 'string'
        ? stripHtml(rawFull)
        : stripHtml(rawFull?.html || rawFull?.text || '');
    // rss-parser 将 media 命名空间解析到 item.media 下
    const pickUrl = (v) => {
      if (!v) return '';
      if (typeof v === 'string') return v;
      if (v.$ && v.$.url) return v.$.url;
      if (Array.isArray(v)) {
        const f = v.find((x) => x && x.$ && x.$.url);
        return f ? f.$.url : '';
      }
      if (v.url) return v.url;
      return '';
    };
    const mediaObj = it.media || {};
    const mediaUrl =
      pickUrl(mediaObj.content) ||
      pickUrl(mediaObj.thumbnail) ||
      (it.enclosure && it.enclosure.url ? it.enclosure.url : '');
    // 正文 HTML 中提取第一张图片（多数中文源图片嵌在正文里）
    const imgMatch = /<img[^>]+src=["']([^"']+)["']/i.exec(String(rawFull || ''));
    let imageUrl = (imgMatch ? imgMatch[1] : '') || (mediaUrl || '').trim();
    // 过滤视频/音频/文档等非图片链接
    if (imageUrl && /\.(mp4|mp3|m4a|webm|ogg|pdf|zip|docx?)(\?|$)/i.test(imageUrl)) {
      imageUrl = '';
    }
    return {
      source: it.feed.source,
      title,
      title_zh: zh?.title || null,
      summary,
      summary_zh: zh?.summary || null,
      full_text_en: fullText ? fullText.slice(0, 12000) : null,
      image_url: imageUrl || null,
      link: it.link.trim(),
      category: categorize(title, it.feed.category || '行业动态'),
      lang: detectLang(title),
      pub_date: toDate(it).toISOString(),
    };
  });

  // 英文资讯全文翻译（服务端免费引擎，入库即译，用户无需 VPN 即可读中文全文）
  let fullTranslated = 0;
  for (const r of rows) {
    if (r.lang !== 'en' || !r.full_text_en || r.full_text_zh) continue;
    try {
      r.full_text_zh = await translateFullTextGoogle(r.full_text_en);
      fullTranslated++;
    } catch (e) {
      console.warn(`[全文翻译失败] ${r.source}: ${e.message}`);
    }
  }
  if (fullTranslated > 0) console.log(`[全文翻译] ${fullTranslated} 篇`);

  if (DRY_RUN) {
    console.log(`[干跑] 共 ${rows.length} 条，前 10 条预览：`);
    for (const r of rows.slice(0, 10)) {
      console.log(`- [${r.category}] ${r.title_zh || r.title} (${r.source})`);
    }
    console.log(
      `完成: 抓取 ${items.length} 条, 去重后 ${uniq.length} 条, 拟入库 ${rows.length} 条` +
        (failed.length ? `, 失败源 ${failed.length} 个` : ''),
    );
    if (failed.length) console.log(failed.join('\n'));
    return;
  }

  if (rows.length > 0) {
    const { error } = await supabase.from('news_items').upsert(rows, { onConflict: 'link' });
    if (error) {
      console.error('入库失败:', error.message);
      process.exit(1);
    }
  }

  console.log(
    `完成: 抓取 ${items.length} 条, 去重后 ${uniq.length} 条, 入库 ${rows.length} 条` +
      (failed.length ? `, 失败源 ${failed.length} 个` : ''),
  );
  if (failed.length) console.log(failed.join('\n'));
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
