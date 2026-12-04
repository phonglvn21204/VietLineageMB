import 'package:flutter/material.dart';

import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/widgets/workspace_heading.dart';

import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  bool _proposals = false;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(AppStrings.feedbackTitle)),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSizes.page),
            children: [
              const WorkspaceHeading(
                title: AppStrings.feedbackTitle,
                description: AppStrings.feedbackTracking,
                icon: AppAssets.feedbackIcon,
              ),
              const SizedBox(height: AppSizes.medium),
              FilledButton.icon(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(builder: (_) => const _FeedbackForm()),
                ),
                icon: const Icon(AppAssets.feedbackIcon),
                label: const Text(AppStrings.feedbackPreview),
              ),
              const SizedBox(height: AppSizes.medium),
              Wrap(
                spacing: AppSizes.small,
                children: [
                  ChoiceChip(
                    label: const Text(AppStrings.feedbackMine),
                    selected: !_proposals,
                    onSelected: (_) => setState(() => _proposals = false),
                  ),
                  ChoiceChip(
                    label: const Text(AppStrings.feedbackProposals),
                    selected: _proposals,
                    onSelected: (_) => setState(() => _proposals = true),
                  ),
                ],
              ),
              const SizedBox(height: AppSizes.small),
              Card(
                  child: ListTile(
                title: Text(_proposals
                    ? AppStrings.feedbackProposalHelp
                    : AppStrings.feedbackUnavailable),
              )),
            ],
          ),
        ),
      );
}

class _FeedbackForm extends StatelessWidget {
  const _FeedbackForm();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(AppStrings.feedbackTitle)),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSizes.page),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              Text(AppStrings.feedbackIntro,
                  style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(height: AppSizes.medium),
              const _FeedbackFields(),
              const SizedBox(height: AppSizes.medium),
              const Text(AppStrings.feedbackUnavailable),
              const SizedBox(height: AppSizes.small),
              const FilledButton(
                onPressed: null,
                child: Text(AppStrings.sendFeedback),
              ),
            ],
          ),
        ),
      );
}

class _FeedbackFields extends StatefulWidget {
  const _FeedbackFields();

  @override
  State<_FeedbackFields> createState() => _FeedbackFieldsState();
}

class _FeedbackFieldsState extends State<_FeedbackFields> {
  String? _topic;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InputDecorator(
            decoration:
                const InputDecoration(labelText: AppStrings.feedbackTopic),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _topic,
                isExpanded: true,
                onChanged: (value) => setState(() => _topic = value),
                items: [
                  for (final topic in [
                    AppStrings.feedbackGenealogy,
                    AppStrings.feedbackTechnical,
                    AppStrings.feedbackSuggestion,
                  ])
                    DropdownMenuItem(value: topic, child: Text(topic)),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSizes.gap),
          const TextField(
            maxLength: 120,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(labelText: AppStrings.feedbackSubject),
          ),
          const SizedBox(height: AppSizes.gap),
          const TextField(
            minLines: 4,
            maxLines: 8,
            maxLength: 1500,
            decoration: InputDecoration(labelText: AppStrings.feedbackDetails),
          ),
        ],
      );
}
