import 'dart:math';

import 'package:binaa_design_system/binaa_design_system.dart';
import 'package:binaa_game_engine/binaa_game_engine.dart';
import 'package:binaa_l10n/binaa_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// One page of a story: a picture (content item) and its narration (text
/// key of the activity's locale texts).
class StoryPage {
  const StoryPage({required this.pictureItemId, required this.textKey});

  final String pictureItemId;
  final String textKey;
}

/// One question of a story.
class StoryQuestion {
  const StoryQuestion({
    required this.textKey,
    required this.afterPage,
    required this.answerPage,
    required this.answerItemId,
    required this.optionItemIds,
  });

  final String textKey;

  /// Pages read before the question (1-based count).
  final int afterPage;

  /// Page (1-based) that holds the answer: hint level 2 goes back to it.
  final int answerPage;
  final String answerItemId;

  /// Answer cards, answer included, in content order.
  final List<String> optionItemIds;
}

/// One trial = one question, after the pages that come before it.
class StoryTrial extends Trial {
  StoryTrial({
    required List<StoryPage> pages,
    required this.questionIndex,
    required this.firstPage,
    required this.afterPage,
    required this.answerPage,
    required this.question,
  }) : pages = List.unmodifiable(pages);

  /// All pages of the story.
  final List<StoryPage> pages;
  final int questionIndex;

  /// Index of the first page shown (the first page not read for an earlier
  /// question). Equal to [afterPage] when no new page comes first.
  final int firstPage;

  /// Pages read before the question.
  final int afterPage;

  /// Index (0-based) of the page with the answer.
  final int answerPage;

  /// The question, drawn by [ChoiceBoard].
  final ChoiceBoardTrial question;

  /// The words of page [page] (0-based), or of the question (null).
  PromptWord wordOn(int? page) =>
      PromptWord(page == null ? question.promptKey! : pages[page].textKey);

  @override
  String get itemId => question.itemId;
}

/// ENG.STORY (catalog §4.2 #20, family F7 Story, BK-085): a picture story
/// read page by page, with questions between or after the pages.
class StoryPreset extends EnginePreset<StoryTrial> {
  const StoryPreset();

  static final EngineId id = EngineId('ENG.STORY');

  /// A wrong card of the embedded question.
  static const String wrongAnswer = 'wrong_answer';

  @override
  EngineId get engineId => id;

  @override
  String get familyId => 'F7_STORY';

  @override
  Set<SkillId> get eligibleSkills => {
    SkillId('LNG.STO'),
    SkillId('LNG.QST'),
    SkillId('LNG.REC'),
  };

  /// `engineParams`: `pages` (`{"picture": itemId, "text": key}`) and
  /// `questions` (`{"text": key, "afterPage": n, "answerPage": n,
  /// "answer": itemId, "options": [itemId, …]}`), pages counted from 1.
  static ({List<StoryPage> pages, List<StoryQuestion> questions}) params(
    ActivityConfig config,
  ) {
    final r = JsonFields(config.engineParams, 'engineParams');
    final rawPages = r.list('pages', minLength: 1);
    final pages = [
      for (var i = 0; i < rawPages.length; i++)
        () {
          final f = JsonFields(rawPages[i], '${r.path('pages')}[$i]');
          return StoryPage(
            pictureItemId: f.string('picture'),
            textKey: f.string('text'),
          );
        }(),
    ];
    if (pages.length > 12) {
      throw r.error('pages', 'at most 12 pages');
    }
    final rawQuestions = r.list('questions', minLength: 1);
    final questions = <StoryQuestion>[];
    var previous = 1;
    for (var i = 0; i < rawQuestions.length; i++) {
      final f = JsonFields(rawQuestions[i], '${r.path('questions')}[$i]');
      final afterPage = f.integer('afterPage', min: 1, max: pages.length);
      if (afterPage < previous) {
        throw f.error('afterPage', 'questions must follow the page order');
      }
      previous = afterPage;
      final answerPage = f.integer('answerPage', min: 1, max: afterPage);
      final answer = f.string('answer');
      final rawOptions = f.list('options', minLength: 2);
      final options = <String>[];
      for (var k = 0; k < rawOptions.length; k++) {
        final o = rawOptions[k];
        if (o is! String || o.isEmpty) {
          throw ActivityDataException(
            '${f.path('options')}[$k]',
            'expected an item ID',
          );
        }
        if (options.contains(o)) {
          throw ActivityDataException(
            '${f.path('options')}[$k]',
            'duplicate option $o',
          );
        }
        options.add(o);
      }
      if (options.length > 4) {
        throw f.error('options', 'at most 4 cards');
      }
      if (!options.contains(answer)) {
        throw f.error('answer', 'the answer must be one of the options');
      }
      questions.add(
        StoryQuestion(
          textKey: f.string('text'),
          afterPage: afterPage,
          answerPage: answerPage,
          answerItemId: answer,
          optionItemIds: List.unmodifiable(options),
        ),
      );
    }
    return (pages: List.unmodifiable(pages), questions: questions);
  }

  @override
  void validate(ActivityConfig config, ContentSet content) {
    final p = params(config);
    final ids = {for (final i in content.items) i.itemId};
    for (var i = 0; i < p.pages.length; i++) {
      if (!ids.contains(p.pages[i].pictureItemId)) {
        throw ActivityDataException(
          'engineParams.pages[$i].picture',
          'unknown item ${p.pages[i].pictureItemId}',
        );
      }
    }
    for (var i = 0; i < p.questions.length; i++) {
      for (final o in p.questions[i].optionItemIds) {
        if (!ids.contains(o)) {
          throw ActivityDataException(
            'engineParams.questions[$i].options',
            'unknown item $o',
          );
        }
      }
    }
    if (config.questionCount != p.questions.length) {
      throw ActivityDataException(
        'questionCount',
        'one trial is one question: expected ${p.questions.length}',
      );
    }
  }

  /// What the trial shows first: its first new page, or the question when
  /// no page comes before it. The play area announces the other pages
  /// ([PlayAreaProps.onShowWords]).
  @override
  List<PromptWord> promptWords(StoryTrial trial) => [
    trial.wordOn(trial.firstPage < trial.afterPage ? trial.firstPage : null),
  ];

  @override
  Set<PromptWord> allPromptWords(ActivityConfig config, ContentSet content) {
    final p = params(config);
    return {
      for (final page in p.pages) PromptWord(page.textKey),
      for (final q in p.questions) PromptWord(q.textKey),
    };
  }

  @override
  List<StoryTrial> planTrials(
    ActivityConfig config,
    ContentSet content,
    Random random,
  ) {
    final p = params(config);
    final trials = <StoryTrial>[];
    var read = 0;
    for (var i = 0; i < p.questions.length; i++) {
      final q = p.questions[i];
      final options = q.optionItemIds.toList()..shuffle(random);
      trials.add(
        StoryTrial(
          pages: p.pages,
          questionIndex: i,
          firstPage: read,
          afterPage: q.afterPage,
          answerPage: q.answerPage - 1,
          question: ChoiceBoardTrial(
            itemId: q.answerItemId,
            options: [for (final o in options) ChoiceCard(o, ItemFace(o))],
            answerOptionId: q.answerItemId,
            promptKey: q.textKey,
            defaultErrorType: wrongAnswer,
            errorDetails: {
              for (final o in options)
                if (o != q.answerItemId) o: o,
            },
          ),
        ),
      );
      read = q.afterPage;
    }
    return trials;
  }

  @override
  TrialResponse evaluate(StoryTrial trial, String optionId) =>
      trial.question.judge(optionId);

  @override
  String answerOf(StoryTrial trial) => trial.question.answerOptionId;

  @override
  Widget buildPlayArea(BuildContext context, PlayAreaProps props) =>
      StoryPlayArea(key: ValueKey(props.trial), props: props);
}

/// Pages first (previous / next buttons; in Arabic the next page comes
/// from the left), then the question as a [ChoiceBoard]. Hint level 2
/// goes back to the page with the answer; "next" there returns to the
/// question. While the child still reads, level 2 lights the "next"
/// button and level 3 shows the page with the answer (BK-148).
class StoryPlayArea extends StatefulWidget {
  const StoryPlayArea({super.key, required this.props});

  final PlayAreaProps props;

  @override
  State<StoryPlayArea> createState() => _StoryPlayAreaState();
}

class _StoryPlayAreaState extends State<StoryPlayArea> {
  /// Page shown, or null for the question.
  int? _page;

  /// True after hint level 2 sent the child back to the answer page.
  bool _lookingBack = false;

  StoryTrial get _trial => widget.props.trial as StoryTrial;

  @override
  void initState() {
    super.initState();
    final t = _trial;
    _page = t.firstPage < t.afterPage ? t.firstPage : null;
    _checkHint(0);
  }

  @override
  void didUpdateWidget(StoryPlayArea old) {
    super.didUpdateWidget(old);
    _checkHint(old.props.hintLevel);
  }

  void _checkHint(int before) {
    final props = widget.props;
    final shown = _page;
    final level = props.hintLevel;
    if (level > before) {
      if (_page == null) {
        // The question: look at the page with the answer once more.
        if (before < 2 && level >= 2 && level < 4) _lookBack();
      } else if (level >= 3) {
        if (_lookingBack) {
          _page = null;
          _lookingBack = false;
        } else {
          // Still in the story: the page with the answer comes first.
          _lookBack();
        }
      }
    }
    if (_page != shown) _announce();
  }

  void _lookBack() {
    _page = _trial.answerPage;
    _lookingBack = true;
  }

  /// The player reads the page or the question that is now on the screen.
  void _announce() => widget.props.onShowWords?.call([_trial.wordOn(_page)]);

  void _turn(VoidCallback change) {
    final shown = _page;
    setState(change);
    if (_page != shown) _announce();
  }

  void _next() => _turn(() {
    final page = _page;
    if (page == null) return;
    if (_lookingBack || page + 1 >= _trial.afterPage) {
      _page = null;
      _lookingBack = false;
    } else {
      _page = page + 1;
    }
  });

  void _previous() => _turn(() {
    final page = _page;
    if (page == null) {
      _page = _trial.afterPage - 1;
    } else if (page > 0) {
      _page = page - 1;
    }
    _lookingBack = false;
  });

  @override
  Widget build(BuildContext context) {
    final props = widget.props;
    final trial = _trial;
    final page = _page;
    final open =
        props.phase == RunnerPhase.play || props.phase == RunnerPhase.modelling;
    return LayoutBuilder(
      builder: (context, constraints) {
        final area = constraints.biggest;
        final gap = min(max(6.0, props.targetSize * 0.12), area.height * 0.05);
        // The page buttons never take more than 45% of a very short area
        // (no overflow on the smallest phones).
        final button = min(
          max(ChoiceBoard.minCard, props.targetSize * 0.7),
          max(0.0, (area.height - gap) * 0.45),
        );
        final body = max(0.0, area.height - button - gap);
        final l10n = AppLocalizations.of(context);
        String number(int n) =>
            formatNumeral(n, eastern: props.easternNumerals);
        final canPrevious = page == null ? trial.afterPage > 0 : page > 0;
        // A low area (a phone in landscape): the page buttons stand beside
        // the page, so picture, words and answers get the whole height
        // (BK-149, C77).
        final low =
            area.height < 4 * BinaaSizes.childTouchTarget &&
            area.width > area.height * 2;
        final beside = BinaaSizes.childTouchTarget;
        final dots = page == null
            ? null
            : CounterDots(
                key: const Key('storyPageDots'),
                total: trial.pages.length,
                done: page + 1,
                dotSize: low ? min(12, area.height * 0.07) : button * 0.3,
                semanticLabel: l10n.playPageOf(
                  number(page + 1),
                  number(trial.pages.length),
                ),
              );
        final dotsRoom = low && dots != null ? area.height * 0.13 : 0.0;
        final room = low
            ? Size(
                max(0, area.width - 2 * (beside + gap)),
                max(0, area.height - dotsRoom),
              )
            : Size(area.width, body);
        final content = page == null
            ? ChoiceBoard(
                key: const Key('storyQuestion'),
                props: PlayAreaProps(
                  trial: trial.question,
                  phase: props.phase,
                  hintLevel: props.hintLevel,
                  wrongOptionId: props.wrongOptionId,
                  content: props.content,
                  strings: props.strings,
                  addressee: props.addressee,
                  onChoose: props.onChoose,
                  targetSize: props.targetSize,
                  assetRoot: props.assetRoot,
                  easternNumerals: props.easternNumerals,
                ),
              )
            : _PageView(
                key: Key('storyPage_$page'),
                props: props,
                page: trial.pages[page],
                size: room,
                highlighted: _lookingBack,
              );
        final previous = _PageButton(
          key: const Key('storyPrevious'),
          size: low ? beside : button,
          label: l10n.playPreviousPage,
          icon: Icons.arrow_back_rounded,
          onTap: open && canPrevious && props.phase != RunnerPhase.modelling
              ? _previous
              : null,
        );
        final next = _PageButton(
          key: const Key('storyNext'),
          size: low ? beside : button,
          label: l10n.playNextPage,
          icon: Icons.arrow_forward_rounded,
          onTap: open && page != null ? _next : null,
          lit: open && page != null && props.hintLevel >= 2,
        );
        if (low) {
          return Row(
            children: [
              previous,
              SizedBox(width: gap),
              Expanded(
                child: Column(
                  children: [
                    Expanded(child: content),
                    if (dots != null)
                      SizedBox(
                        height: dotsRoom,
                        child: Center(child: dots),
                      ),
                  ],
                ),
              ),
              SizedBox(width: gap),
              next,
            ],
          );
        }
        return Column(
          children: [
            SizedBox(height: body, child: content),
            SizedBox(height: gap),
            SizedBox(
              height: button,
              child: Row(
                children: [
                  previous,
                  Expanded(
                    child: Center(
                      child: dots == null
                          ? const SizedBox.shrink()
                          : FittedBox(fit: BoxFit.scaleDown, child: dots),
                    ),
                  ),
                  next,
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// One page: the picture and its narration below it.
class _PageView extends StatelessWidget {
  const _PageView({
    super.key,
    required this.props,
    required this.page,
    required this.size,
    required this.highlighted,
  });

  final PlayAreaProps props;
  final StoryPage page;
  final Size size;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final palette = BinaaPlayPalette.of(tokens);
    final item = props.content.item(page.pictureItemId);
    final text = props.strings.has(page.textKey)
        ? props.strings.text(page.textKey, addressee: props.addressee)
        : page.textKey;
    final style = Theme.of(context).textTheme.titleLarge
        ?.copyWith(color: tokens.ink);
    final narration = _FittedWords(
      key: const Key('storyNarration'),
      text: text,
      style: style ?? const TextStyle(),
    );
    final border = highlighted ? max(3.0, size.shortestSide * 0.012) : 1.5;
    // A short, wide area (phones in landscape): the narration sits beside
    // the picture (start edge first), so its lines are never cut.
    final wide = size.width > size.height * 1.5;
    final pad = max(8.0, size.shortestSide * 0.04);
    final picture = wide
        ? max(0.0, min(size.height - 2 * (pad + border), size.width * 0.4))
        : min(size.height * 0.62, size.width * 0.8);
    final image = ExcludeSemantics(
      child: ItemPicture(
        item: item,
        size: wide ? picture : picture * 0.84,
        assetRoot: props.assetRoot,
      ),
    );
    return Center(
      child: Container(
        width: wide
            ? size.width
            : min(size.width, max(picture * 1.6, picture + 32)),
        padding: EdgeInsets.all(pad),
        decoration: BoxDecoration(
          color: palette.cardFill,
          borderRadius: BorderRadius.circular(max(12.0, picture * 0.08)),
          border: Border.all(
            color: highlighted
                ? palette.hintGlow
                : palette.outline ?? palette.cardBorder,
            width: border,
          ),
        ),
        child: wide
            ? Row(
                children: [
                  image,
                  SizedBox(width: pad),
                  Expanded(child: narration),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  image,
                  SizedBox(height: picture * 0.04),
                  Flexible(child: narration),
                ],
              ),
      ),
    );
  }
}

/// Words as large as their room allows, never cut (BK-149, C77).
class _FittedWords extends StatelessWidget {
  const _FittedWords({super.key, required this.text, required this.style});

  final String text;
  final TextStyle style;

  static const double _largest = 40;
  static const double _smallest = 14;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    return LayoutBuilder(
      builder: (context, room) {
        var size = _largest;
        for (; size > _smallest; size -= 1) {
          final painter = TextPainter(
            text: TextSpan(
              text: text,
              style: style.copyWith(fontSize: size),
            ),
            textAlign: TextAlign.center,
            textDirection: direction,
            textScaler: scaler,
          )..layout(maxWidth: room.maxWidth);
          // No word is broken over two lines.
          final fits =
              painter.height <= room.maxHeight &&
              painter.minIntrinsicWidth <= room.maxWidth;
          painter.dispose();
          if (fits) break;
        }
        return Text(
          text,
          textAlign: TextAlign.center,
          style: style.copyWith(fontSize: size),
        );
      },
    );
  }
}

/// A large page button (≥ 64 dp) the switch highlight can reach.
class _PageButton extends StatelessWidget {
  const _PageButton({
    super.key,
    required this.size,
    required this.label,
    required this.icon,
    required this.onTap,
    this.lit = false,
  });

  final double size;
  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  /// A glowing ring: help, go on here.
  final bool lit;

  @override
  Widget build(BuildContext context) {
    final tokens = BinaaTokens.of(context);
    final palette = BinaaPlayPalette.of(tokens);
    final enabled = onTap != null;
    return ScanTarget(
      onActivate: onTap,
      borderRadius: BorderRadius.circular(size / 2),
      child: Semantics(
        button: true,
        enabled: enabled,
        label: label,
        excludeSemantics: true,
        child: Opacity(
          opacity: enabled ? 1 : palette.dimmedOpacity,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: palette.cardFill,
                shape: BoxShape.circle,
                border: Border.all(
                  color: lit
                      ? palette.hintGlow
                      : palette.outline ?? palette.cardBorder,
                  width: lit ? max(4, size * 0.08) : 2,
                ),
              ),
              child: Icon(icon, size: size * 0.55, color: tokens.primary),
            ),
          ),
        ),
      ),
    );
  }
}
