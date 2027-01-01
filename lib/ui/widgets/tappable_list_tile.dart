// SPDX-FileCopyrightText: 2026 Délia Cheminot <delia@cheminot.net>
//
// SPDX-License-Identifier: AGPL-3.0-only AND LicenseRef-Proxy AND LicenseRef-Digital-storefront-exception-1.2

import 'package:flutter/material.dart';
import 'package:mona/data/model/schedule_color.dart';
import 'package:mona/ui/widgets/schedule_dot.dart';
import 'package:mona/ui/widgets/titled_card.dart';

/// @agent claude-opus-5-6
class TappableListTile extends StatelessWidget {
  const TappableListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.fitsTitle = false,
    this.colors = const [],
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool fitsTitle;
  final List<ScheduleColor> colors;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        leading: leading,
        title: DottedText(
          colors: colors,
          child: fitsTitle ? FittingText(title) : Text(title),
        ),
        subtitle: subtitle == null ? null : Text(subtitle!),
        trailing: trailing,
        onTap: onTap,
      ),
    );
  }
}
