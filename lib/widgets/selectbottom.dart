import 'package:dailyanimelist/constant.dart';
import 'package:dailyanimelist/pages/settings/optiontile.dart';
import 'package:dailyanimelist/util/responsive_helper.dart';
import 'package:dailyanimelist/widgets/custombutton.dart';
import 'package:dailyanimelist/widgets/headerwidget.dart';
import 'package:dailyanimelist/widgets/selecttopper.dart';
import 'package:dal_commons/dal_commons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:dailyanimelist/generated/l10n.dart';

class SelectDate extends StatelessWidget {
  final DateTime? selectDate;
  final ValueChanged<DateTime>? onChanged;
  final ValueChanged<String>? onChangedFormatted;
  const SelectDate(
      {Key? key, this.selectDate, this.onChanged, this.onChangedFormatted})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () async {
        final datetime = await showDatePicker(
          context: context,
          initialDate: selectDate ?? DateTime.now(),
          firstDate: DateTime.utc(1970),
          lastDate: DateTime.utc(2030),
          builder: (BuildContext context, Widget? child) {
            return child ?? SB.z;
          },
        );
        if (datetime != null) {
          if (onChanged != null) onChanged!(datetime);
          if (onChangedFormatted != null)
            onChangedFormatted!(DateFormat("yyyy-MM-dd").format(datetime));
        }
      },
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 5, horizontal: 5),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.date_range,
              size: 16,
            ),
            const SizedBox(width: 10),
            title(getFormattedDate(selectDate))
          ],
        ),
      ),
    );
  }

  String getFormattedDate(_selectDate) {
    try {
      return DateFormat("yyyy-MM-dd").format(_selectDate);
    } catch (e) {
      return S.current.Select;
    }
  }
}

enum SelectType { select_sheet, select_top, dropdown }

class SelectButton extends StatefulWidget {
  final List<String> options;
  final List<String>? displayValues;
  final String? selectedOption;
  final Function(String)? onChanged;
  final String? popupText;
  final IconData? iconToUse;
  final bool useIcon;
  final Widget? child;
  final FontStyle? fontStyle;
  final bool reverseIcon;
  final bool showSelectWhenNull;
  final int? colorVal;
  final SelectType selectType;
  final Map<String, IconData>? iconMap;
  final double? iconSize;
  final bool useShadowChild;
  final EdgeInsets? shadowPadding;
  final Offset? dropdownOffset;
  const SelectButton({
    Key? key,
    required this.options,
    this.displayValues,
    this.selectedOption,
    this.popupText,
    this.useIcon = false,
    this.child,
    this.fontStyle,
    this.reverseIcon = true,
    this.colorVal,
    this.selectType = SelectType.select_sheet,
    this.showSelectWhenNull = false,
    this.iconToUse = Icons.category,
    this.onChanged,
    this.iconMap,
    this.iconSize,
    this.useShadowChild = false,
    this.shadowPadding,
    this.dropdownOffset,
  }) : super(key: key);

  @override
  _SelectButtonState createState() => _SelectButtonState();
}

class _SelectButtonState extends State<SelectButton> {
  String? option;

  @override
  void initState() {
    super.initState();
    option = widget.selectedOption;
  }

  @override
  void didUpdateWidget(covariant SelectButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (option != null &&
        widget.selectedOption != null &&
        option!.notEquals(widget.selectedOption) &&
        mounted) {
      option = widget.selectedOption;
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.selectType == SelectType.dropdown) {
      return _dropdown();
    }
    return _otherSelectOptions();
  }

  PopupMenuButton<String> _dropdown() {
    return PopupMenuButton<String>(
      onSelected: _onValueSelect,
      child: widget.child,
      offset: widget.dropdownOffset ?? Offset.zero,
      itemBuilder: (context) => widget.options
          .map((e) => PopupMenuItem<String>(value: e, child: getIconText(e)))
          .toList(),
    );
  }

  Widget getIconText(String currOption) {
    var iconMap = widget.iconMap;
    var displayText = getDisplayText(currOption);
    if (iconMap != null) {
      var iconData = iconMap[currOption];
      if (iconData != null) {
        return iconAndText(iconData, displayText);
      }
    }
    return Text(displayText);
  }

  Widget _otherSelectOptions() {
    final child = widget.child ??
        (widget.useIcon
            ? Icon(widget.iconToUse, size: widget.iconSize)
            : title(getDisplayText(option),
                fontStyle: widget.fontStyle, colorVal: widget.colorVal));
    if (widget.useShadowChild) {
      return ShadowButton(
        onPressed: _onTap,
        child: child,
        padding: widget.shadowPadding,
      );
    }
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: _onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 5, horizontal: 5),
        child: child,
      ),
    );
  }

  Future<void> _showAnchoredMenu() async {
    final button = context.findRenderObject() as RenderBox;
    final overlay =
        Navigator.of(context).overlay!.context.findRenderObject() as RenderBox;
    final position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(Offset(0, button.size.height), ancestor: overlay),
        button.localToGlobal(button.size.bottomRight(Offset.zero),
            ancestor: overlay),
      ),
      Offset.zero & overlay.size,
    );
    final value = await showMenu<String>(
      context: context,
      position: position,
      constraints: BoxConstraints(minWidth: button.size.width),
      items: [
        if (widget.popupText != null)
          PopupMenuItem<String>(
            enabled: false,
            child: Text(
              widget.popupText!,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        for (final value in widget.options)
          PopupMenuItem<String>(
            value: value,
            child: Row(
              children: [
                Icon(
                  value == option
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  size: 18,
                ),
                const SizedBox(width: 12),
                Flexible(child: Text(getDisplayText(value))),
              ],
            ),
          ),
      ],
    );
    if (value != null) _onValueSelect(value);
  }

  void _onTap() {
    switch (widget.selectType) {
      case SelectType.select_sheet:
        if (ResponsiveHelper.isExpandedOrLarger(context)) {
          _showAnchoredMenu();
          break;
        }
        showCustomSheet(
            context: context,
            child: SelectSheet(
              displayValues: widget.displayValues,
              onChanged: _onValueSelect,
              popupText: widget.popupText,
              options: widget.options,
              selectedOption: option,
            ));
        break;
      case SelectType.select_top:
        showTopSheet(
          context: context,
          child: SelectTopper(
            displayValues: widget.displayValues,
            onChanged: _onValueSelect,
            popupText: widget.popupText,
            options: widget.options,
            selectedOption: option,
          ),
        );
        break;
      default:
    }
  }

  void _onValueSelect(String value) {
    if (mounted) {
      widget.onChanged!(value);
      setState(() {
        option = value;
      });
    }
  }

  String getDisplayText(String? selectedOption) {
    if (widget.showSelectWhenNull && selectedOption == null) {
      return S.current.Select;
    }
    String? _option;
    var showValues = widget.displayValues ?? widget.options;
    if (selectedOption != null) {
      var index = widget.options.indexOf(selectedOption);
      index = index == -1 ? 0 : index;
      _option = showValues.elementAt(index);
    }
    return (_option ?? S.current.Select);
  }
}

class SelectSheet extends StatefulWidget {
  final List<String> options;
  final List<String>? displayValues;
  final String? selectedOption;
  final Function(String)? onChanged;
  final String? popupText;
  const SelectSheet(
      {Key? key,
      required this.options,
      this.displayValues,
      this.selectedOption,
      this.popupText,
      this.onChanged})
      : super(key: key);

  @override
  _SelectSheetState createState() => _SelectSheetState();
}

class _SelectSheetState extends State<SelectSheet> {
  String? option;

  @override
  void initState() {
    super.initState();
    option = widget.selectedOption;
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        if (widget.popupText != null)
          Padding(
            padding: EdgeInsets.only(top: 30, left: 20.0, right: 20.0),
            child: Text(widget.popupText ?? '',
                style: Theme.of(context).textTheme.titleLarge),
          ),
        ListView.builder(
          shrinkWrap: true,
          itemCount: widget.options.length,
          padding: EdgeInsets.symmetric(vertical: 30),
          itemBuilder: (_, index) {
            String displayText = widget.displayValues == null
                ? widget.options.elementAt(index)
                : widget.displayValues!.elementAt(index);
            return OptionTile(
              // iconData: ,
              contentPadding: EdgeInsets.symmetric(horizontal: 20),
              iconData: (option != null &&
                      option!.equals(widget.options.elementAt(index)))
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,
              onPressed: () {
                widget.onChanged!(widget.options.elementAt(index));
                if (mounted)
                  setState(() {
                    option = widget.options.elementAt(index);
                  });
                Navigator.pop(context);
              },
              text: displayText,
            );
          },
        )
      ],
    );
  }
}

class SelectBar extends StatelessWidget {
  final List<String> options;
  final String? selectedOption;
  final void Function(String?) onChanged;
  final void Function()? onClear;
  final bool shouldBreak;
  final bool disabled;
  final String disabledReason;
  final EdgeInsets? listPadding;
  const SelectBar({
    Key? key,
    required this.options,
    this.selectedOption,
    this.onClear,
    this.disabledReason = "",
    this.disabled = false,
    this.shouldBreak = true,
    required this.onChanged,
    this.listPadding,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (disabled) {
      return showNoContent(text: disabledReason);
    }

    if (options.length > 30 && shouldBreak) {
      var listOne = options.getRange(0, 30).toList();
      var listTwo = options.getRange(30, options.length).toList();
      return Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _selectBarWidget(listOne),
          const SizedBox(height: 15),
          _selectBarWidget(listTwo, listPadEnd: 20)
        ],
      );
    } else {
      return _selectBarWidget(options);
    }
  }

  Widget _selectBarWidget(List<String> list, {double listPadEnd = 0}) {
    return HeaderWidget(
      header: list,
      contentPadding: EdgeInsets.symmetric(horizontal: 3),
      itemPadding: EdgeInsets.symmetric(horizontal: 14.0),
      fontSize: 15,
      shouldAnimate: false,
      formatText: true,
      tapToDisable: true,
      height: 55.0,
      listPadding:
          listPadding ?? EdgeInsets.only(left: 15 + listPadEnd, right: 45),
      selectedIndex: list.indexOf(selectedOption ?? ''),
      onPressed: (index) => index != -1
          ? onChanged(list.elementAt(index))
          : (onClear == null ? () {} : onClear!()),
    );
  }
}

class MutiSelectBar extends StatelessWidget {
  final List<String> options;
  final List<String>? includedOptions;
  final List<String>? excludedOptions;
  final Function(List<String>, List<String>) onChanged;
  final Function() onClear;
  const MutiSelectBar(
      {Key? key,
      required this.options,
      required this.onClear,
      this.excludedOptions,
      this.includedOptions,
      required this.onChanged})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (options.length > 30) {
      var listOne = options.getRange(0, 30).toList();
      var listTwo = options.getRange(30, options.length).toList();
      return Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _multiSelectBar(listOne),
          const SizedBox(height: 15),
          _multiSelectBar(listTwo, listPadding: 20.0)
        ],
      );
    } else {
      return _multiSelectBar(options);
    }
  }

  Widget _multiSelectBar(list, {double listPadding = 0}) {
    return IncludeExcludeWidget(
      header: list,
      include: includedOptions ?? [],
      exclude: excludedOptions ?? [],
      contentPadding: EdgeInsets.symmetric(horizontal: 3),
      itemPadding: EdgeInsets.symmetric(horizontal: 8),
      fontSize: 15,
      shouldAnimate: false,
      formatText: true,
      tapToDisable: true,
      listPadding: EdgeInsets.only(left: 15 + listPadding, right: 45),
      includeBgColor: Colors.green.shade900,
      excludeBgColor: Colors.red.shade900,
      onPressed: (include, exclude) => include.isEmpty && exclude.isEmpty
          ? onClear()
          : onChanged(include, exclude),
    );
  }
}

class ThreeStateSelectBar extends StatelessWidget {
  final List<String> options;
  final List<String>? apiValues;
  final String? selectedOption;
  final String? threeStateOption;
  final void Function(String?) onChanged;
  final void Function()? onClear;
  final bool shouldBreak;
  final bool disabled;
  final String disabledReason;
  final EdgeInsets? listPadding;
  const ThreeStateSelectBar({
    Key? key,
    required this.options,
    this.apiValues,
    this.selectedOption,
    this.threeStateOption,
    this.onClear,
    this.disabledReason = "",
    this.disabled = false,
    this.shouldBreak = true,
    required this.onChanged,
    this.listPadding,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (disabled) {
      return showNoContent(text: disabledReason);
    }

    if (options.length > 30 && shouldBreak) {
      var listOne = options.getRange(0, 30).toList();
      var listTwo = options.getRange(30, options.length).toList();
      return Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _selectBarWidget(listOne),
          const SizedBox(height: 15),
          _selectBarWidget(listTwo, listPadEnd: 20)
        ],
      );
    } else {
      return _selectBarWidget(options);
    }
  }

  Widget _selectBarWidget(List<String> list, {double listPadEnd = 0}) {
    return Container(
      height: 55.0,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: listPadding ?? EdgeInsets.only(left: 15 + listPadEnd, right: 45),
        itemCount: list.length,
        itemBuilder: (context, index) {
          final displayValue = list[index];
          final apiValue = apiValues != null && index < apiValues!.length
              ? apiValues![index]
              : displayValue;
          final isThreeState = apiValue == threeStateOption;

          if (isThreeState) {
            return _buildThreeStateButton(context, displayValue, apiValue);
          } else {
            return _buildRegularButton(context, displayValue, apiValue);
          }
        },
      ),
    );
  }

  Widget _buildThreeStateButton(BuildContext context, String displayValue, String apiValue) {
    Color? bgColor;
    String displayText = displayValue;

    if (selectedOption == 'not_in_list') {
      bgColor = Colors.red.shade300;
      displayText = 'Not in List';
    } else if (selectedOption == 'in_list') {
      bgColor = Colors.green.shade300;
      displayText = 'In List';
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 3),
      child: selectedOption == 'not_in_list' || selectedOption == 'in_list'
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 3.0),
              child: ShadowButton(
                onPressed: () => _handleThreeStateClick(),
                padding: EdgeInsets.symmetric(horizontal: 14.0, vertical: 2.0),
                backgroundColor: bgColor,
                child: Text(
                  displayText,
                  style: TextStyle(fontSize: 15),
                ),
              ),
            )
          : PlainButton(
              onPressed: () => _handleThreeStateClick(),
              padding: EdgeInsets.symmetric(horizontal: 14.0),
              child: Text(
                displayText,
                style: TextStyle(
                  fontSize: 15,
                  color: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.color
                      ?.withOpacity(0.4),
                ),
              ),
            ),
    );
  }

  void _handleThreeStateClick() {
    if (selectedOption == null || (selectedOption != 'not_in_list' && selectedOption != 'in_list')) {
      // State 1 → State 2: Unselected → Not in List (red)
      onChanged('not_in_list');
    } else if (selectedOption == 'not_in_list') {
      // State 2 → State 3: Not in List → In List (green)
      onChanged('in_list');
    } else {
      // State 3 → State 1: In List → Unselected
      if (onClear != null) {
        onClear!();
      } else {
        onChanged(null);
      }
    }
  }

  Widget _buildRegularButton(BuildContext context, String displayValue, String apiValue) {
    final isSelected = selectedOption == apiValue && selectedOption != 'not_in_list' && selectedOption != 'in_list';

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 3),
      child: isSelected
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 3.0),
              child: ShadowButton(
                onPressed: () {
                  if (onClear != null) {
                    onClear!();
                  } else {
                    onChanged(null);
                  }
                },
                padding: EdgeInsets.symmetric(horizontal: 14.0, vertical: 2.0),
                child: Text(
                  displayValue,
                  style: TextStyle(fontSize: 15),
                ),
              ),
            )
          : PlainButton(
              onPressed: () => onChanged(apiValue),
              padding: EdgeInsets.symmetric(horizontal: 14.0),
              child: Text(
                displayValue,
                style: TextStyle(
                  fontSize: 15,
                  color: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.color
                      ?.withOpacity(0.4),
                ),
              ),
            ),
    );
  }
}

class MultiSelectDropdown extends StatelessWidget {
  final List<String> options;
  final List<String>? includedOptions;
  final List<String>? excludedOptions;
  final Function(List<String>, List<String>) onChanged;
  final Function() onClear;
  const MultiSelectDropdown({
    super.key,
    required this.options,
    this.includedOptions,
    this.excludedOptions,
    required this.onChanged,
    required this.onClear,
  });

  Widget _selectedOption(String value, bool included) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5.0, vertical: 5.0),
      child: ShadowButton(
        onPressed: () {
          if (included) {
            includedOptions?.remove(value);
            excludedOptions?.add(value);
          } else {
            excludedOptions?.remove(value);
            includedOptions?.add(value);
          }
          onChanged(includedOptions ?? [], excludedOptions ?? []);
        },
        overlayColor: Colors.transparent,
        backgroundColor: included ? Colors.green.shade900 : Colors.red.shade900,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value.standardize()!,
              style: TextStyle(color: Colors.white),
            ),
            IconButton(
              icon: Icon(
                Icons.close,
                color: Colors.white,
              ),
              onPressed: () {
                if (included) {
                  includedOptions?.remove(value);
                } else {
                  excludedOptions?.remove(value);
                }
                onChanged(includedOptions ?? [], excludedOptions ?? []);
              },
            )
          ],
        ),
      ),
    );
  }

  Widget _dropdown() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: PopupMenuButton<String>(
        onSelected: (value) {
          includedOptions?.add(value);
          onChanged(includedOptions ?? [], excludedOptions ?? []);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Text(S.current.Select),
        ),
        itemBuilder: (context) {
          final available = [...options];
          available.sort();
          return available
            .map((e) =>
                PopupMenuItem<String>(value: e, child: Text(e.standardize()!)))
            .toList();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Wrap(
            children: [
              for (var option in includedOptions ?? [])
                _selectedOption(option, true),
              for (var option in excludedOptions ?? [])
                _selectedOption(option, false),
              _dropdown()
            ],
          ),
        ),
      ],
    );
  }
}
