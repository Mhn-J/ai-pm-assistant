const fs = require('fs');
const path = 'D:\\Ai\\Harness\\学习笔记\\ai-pm-assistant\\app\\assets\\learning\\lessons';
const termsPath = 'D:\\Ai\\Harness\\学习笔记\\ai-pm-assistant\\app\\assets\\learning\\terms.json';
const terms = JSON.parse(fs.readFileSync(termsPath, 'utf8'));
const termIds = new Set(terms.map(t => t.id));
const lines = [];
let allOk = true;

for (let i = 1; i <= 8; i++) {
  const f = path + '\\8.' + i + '.json';
  let j;
  try {
    j = JSON.parse(fs.readFileSync(f, 'utf8'));
  } catch (e) {
    allOk = false;
    lines.push('8.' + i + ' JSON.parse FAIL: ' + e.message);
    continue;
  }
  const errs = [];
  if (j.id !== '8.' + i) errs.push('id=' + j.id);
  if (j.module !== 8) errs.push('module=' + j.module);
  if (j.level !== 'required') errs.push('level=' + j.level);
  if (!j.title) errs.push('no title');
  if (!j.intro) errs.push('no intro');
  if (!Array.isArray(j.blocks) || j.blocks.length < 5 || j.blocks.length > 8) errs.push('blocks=' + (j.blocks ? j.blocks.length : 'none'));
  else {
    const okTypes = ['p','h','ul','tip','table','term','case'];
    j.blocks.forEach((b, idx) => {
      if (!okTypes.includes(b.t)) errs.push('block[' + idx + '].t=' + b.t);
      if (b.t === 'tip' && (!b.title || !b.x)) errs.push('tip[' + idx + '] missing title/x');
      if (b.t === 'table' && (!Array.isArray(b.head) || !Array.isArray(b.rows))) errs.push('table[' + idx + '] missing head/rows');
      if (b.t === 'term' && (!b.w || !b.x)) errs.push('term[' + idx + '] missing w/x');
    });
  }
  if (!Array.isArray(j.keyPoints) || j.keyPoints.length < 3) errs.push('keyPoints=' + (j.keyPoints ? j.keyPoints.length : 'none'));
  if (!Array.isArray(j.terms)) errs.push('no terms');
  else j.terms.forEach(t => { if (!termIds.has(t)) errs.push('unknown term: ' + t); });
  if (!Array.isArray(j.keywords) || j.keywords.length < 3 || j.keywords.length > 6) errs.push('keywords=' + (j.keywords ? j.keywords.length : 'none'));
  if (!Array.isArray(j.quiz) || j.quiz.length < 3 || j.quiz.length > 4) errs.push('quiz count=' + (j.quiz ? j.quiz.length : 'none'));
  else j.quiz.forEach((q, idx) => {
    if (q.t !== 'single' && q.t !== 'judge') errs.push('quiz[' + idx + '].t=' + q.t);
    if (!q.q || !q.e) errs.push('quiz[' + idx + '] missing q/e');
    if (q.t === 'single') {
      if (!Array.isArray(q.opts) || q.opts.length < 2) errs.push('quiz[' + idx + '] opts bad');
      if (typeof q.a !== 'number' || q.a < 0 || q.a >= q.opts.length) errs.push('quiz[' + idx + '].a bad');
    } else if (typeof q.a !== 'boolean') errs.push('quiz[' + idx + '].a not boolean');
  });
  if (!j.task || !j.task.title || !j.task.do || !j.task.standard || !j.task.example) errs.push('task incomplete');
  // char count
  let text = j.intro + (j.keyPoints || []).join('');
  (j.blocks || []).forEach(b => {
    text += (b.x || '') + (b.title || '') + (b.w || '') + ((b.head || []).join('')) + ((b.rows || []).map(r => r.join('')).join(''));
  });
  (j.quiz || []).forEach(q => { text += q.q + q.e + (q.opts || []).join(''); });
  if (j.task) text += j.task.title + j.task.do + j.task.standard + j.task.example;
  const chars = text.length;
  if (chars < 800 || chars > 1800) errs.push('chars=' + chars);
  lines.push('8.' + i + ' | ' + j.title + ' | chars=' + chars + ' | blocks=' + (j.blocks ? j.blocks.length : 0) + ' | quiz=' + (j.quiz ? j.quiz.length : 0) + ' | terms=' + (j.terms || []).length + ' | kw=' + (j.keywords || []).length + (errs.length ? ' | ERRORS: ' + errs.join('; ') : ' | OK'));
  if (errs.length) allOk = false;
}
lines.push(allOk ? 'ALL OK' : 'HAS ERRORS');
fs.writeFileSync('D:\\Ai\\Harness\\学习笔记\\ai-pm-assistant\\docs\\lesson-drafts\\_m8_validation_report.txt', lines.join('\n'), 'utf8');
console.log('report written');
