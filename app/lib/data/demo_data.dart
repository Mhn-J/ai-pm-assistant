import '../models/news_item.dart';

/// 演示模式示例数据：未配置云端时展示，帮助用户预览界面效果。
class DemoData {
  static List<NewsItem> items() {
    final now = DateTime.now();
    return [
      NewsItem(
        id: 'demo-1',
        source: '量子位',
        title: '2026 年度 AI 十大趋势发布：Agent 进入规模化落地元年',
        summary:
            '报告指出，多模态理解、长程任务规划与端侧推理成为今年最受关注的技术方向，Agent 正从演示走向真实业务场景。',
        link: 'https://www.qbitai.com',
        category: '行业动态',
        lang: 'zh',
        pubDate: now.subtract(const Duration(hours: 2)),
      ),
      NewsItem(
        id: 'demo-2',
        source: '钛媒体',
        title: 'OpenAI 发布新一代推理模型，编程与数学能力大幅提升',
        summary:
            '新模型在复杂代码生成与数学竞赛基准上刷新纪录，同时大幅降低了推理成本，引发开发者社区热议。',
        link: 'https://www.tmtpost.com',
        category: '产品发布',
        lang: 'zh',
        pubDate: now.subtract(const Duration(hours: 5)),
      ),
      NewsItem(
        id: 'demo-3',
        source: '极客公园',
        title: '国内多家大模型公司完成新一轮融资，应用层竞争白热化',
        summary:
            '本月多家头部大模型公司宣布新一轮融资，资金主要投向推理基础设施与垂直行业应用，AI 应用创业进入密集爆发期。',
        link: 'https://www.geekpark.net',
        category: '融资并购',
        lang: 'zh',
        pubDate: now.subtract(const Duration(hours: 8)),
      ),
      NewsItem(
        id: 'demo-4',
        source: 'InfoQ中文',
        title: 'RAG 技术演进路线图：从朴素检索到混合检索与图增强',
        summary:
            '一文梳理检索增强生成（RAG）的关键技术演进：分块策略、向量与关键词混合检索、重排序、图数据库增强等实践要点。',
        link: 'https://www.infoq.cn',
        category: '技术前沿',
        lang: 'zh',
        pubDate: now.subtract(const Duration(hours: 12)),
      ),
      NewsItem(
        id: 'demo-5',
        source: '少数派',
        title: '实测 5 款主流 AI 笔记工具：谁最适合搭建个人知识库',
        summary:
            '从检索能力、AI 总结质量、多端同步到价格，横评 Notion AI、Mem、Reflect 等五款产品，附选购建议。',
        link: 'https://sspai.com',
        category: '工具评测',
        lang: 'zh',
        pubDate: now.subtract(const Duration(days: 1)),
      ),
      NewsItem(
        id: 'demo-6',
        source: 'The Verge AI',
        title: 'Anthropic releases new Claude model with stronger reasoning',
        titleZh: 'Anthropic 发布推理能力更强的新版 Claude 模型',
        summary:
            'The company says the new model scores higher on graduate-level reasoning benchmarks and is better at long agentic tasks.',
        summaryZh:
            '该公司表示，新模型在研究生级推理基准上得分更高，并在长时间 Agent 任务中表现更优。',
        link: 'https://www.theverge.com',
        category: '海外动态',
        lang: 'en',
        fullTextEn:
            'Anthropic has announced the release of its latest Claude model, which it claims sets new records on graduate-level reasoning benchmarks. '
            'The new model handles long agentic tasks more reliably, with improved tool use and fewer errors over extended sessions. '
            'The company emphasized that the model was trained with a focus on safety and helpfulness, and that it will be rolled out gradually to developers through the API. '
            'Early testers report significant improvements in code generation and multi-step planning. '
            'Analysts note that competition in the frontier model space continues to intensify.',
        pubDate: now.subtract(const Duration(days: 1, hours: 3)),
      ),
      NewsItem(
        id: 'demo-7',
        source: '爱范儿',
        title: '端侧 AI 加速落地：新一代手机芯片原生支持大模型推理',
        summary:
            '多家芯片厂商发布面向端侧推理的新一代芯片，宣称可在手机上流畅运行百亿参数级模型，隐私与延迟优势明显。',
        link: 'https://www.ifanr.com',
        category: '行业动态',
        lang: 'zh',
        pubDate: now.subtract(const Duration(days: 1, hours: 6)),
      ),
      NewsItem(
        id: 'demo-8',
        source: 'TechCrunch AI',
        title: 'Open source model ecosystem matures as enterprises adopt',
        titleZh: '开源模型生态走向成熟，企业加速采用',
        summary:
            'A new survey finds that over half of enterprises are running open-weight models in production, citing cost and control.',
        summaryZh:
            '一项新调查发现，超过一半的企业已在生产环境运行开源权重模型，理由是成本与可控性。',
        link: 'https://techcrunch.com',
        category: '开源动态',
        lang: 'en',
        pubDate: now.subtract(const Duration(days: 2)),
      ),
    ];
  }
}
