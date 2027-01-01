"""
按名称 / 扩展名 / 语法 / 时间 排序当前分组的标签页。

只用 Sublime 自带 API，不依赖第三方包。
放到 Packages/User/ 下，重启后在命令面板执行 "Sort Tabs Menu"。
"""

import os

import sublime
import sublime_plugin

# 记录标签页被激活的先后顺序，越晚激活数字越大
_activation_counter = 0
_activation_order = {}


def _touch(view):
    global _activation_counter
    _activation_counter += 1
    _activation_order[view.id()] = _activation_counter


class TabActivationTracker(sublime_plugin.EventListener):
    def on_activated(self, view):
        _touch(view)

    def on_load(self, view):
        _touch(view)


class SortTabsCommand(sublime_plugin.WindowCommand):
    """对当前分组内的标签页排序。"""

    def run(self, by="name", reverse=False):
        window = self.window
        active = window.active_view()
        if active is None:
            sublime.status_message("没有打开的标签页")
            return

        group, _ = window.get_view_index(active)
        views = list(window.views_in_group(group))
        if len(views) < 2:
            sublime.status_message("当前分组只有一个标签页")
            return

        views.sort(key=lambda v: _sort_key(v, by), reverse=reverse)

        for index, view in enumerate(views):
            window.set_view_index(view, group, index)

        window.focus_view(active)
        sublime.status_message("已按 {} 排序 {} 个标签页".format(_label(by), len(views)))


def _sort_key(view, by):
    file_name = view.file_name() or ""
    name = os.path.basename(file_name).lower()

    if by == "extension":
        return (os.path.splitext(file_name)[1].lower(), name)
    if by == "syntax":
        syntax = view.settings().get("syntax") or ""
        return (os.path.basename(syntax).lower(), name)
    if by == "modified":
        return (_mtime(file_name), name)
    if by == "created":
        return (_ctime(file_name), name)
    if by == "activated":
        return (-_activation_order.get(view.id(), 0), name)
    if by == "path":
        return file_name.lower()
    # 默认按名称
    return name


def _mtime(path):
    try:
        return os.path.getmtime(path) if path else 0
    except OSError:
        return 0


def _ctime(path):
    try:
        return os.path.getctime(path) if path else 0
    except OSError:
        return 0


def _label(by):
    return {
        "name": "名称",
        "extension": "扩展名",
        "syntax": "语言",
        "modified": "修改时间",
        "created": "创建时间",
        "activated": "最近激活",
        "path": "完整路径",
    }.get(by, by)


class SortTabsMenuCommand(sublime_plugin.WindowCommand):
    ITEMS = [
        ("按名称", "name"),
        ("按扩展名", "extension"),
        ("按语言 / 语法", "syntax"),
        ("按修改时间（旧→新）", "modified"),
        ("按创建时间（旧→新）", "created"),
        ("按最近激活（最近的在前）", "activated"),
        ("按完整路径", "path"),
    ]

    def run(self):
        self.window.show_quick_panel(
            [label for label, _ in self.ITEMS],
            self._on_done,
        )

    def _on_done(self, index):
        if index < 0:
            return
        self.window.run_command("sort_tabs", {"by": self.ITEMS[index][1]})


class SortTabsByLanguageCommand(sublime_plugin.WindowCommand):
    """把同一分组的标签按语言聚在一起（同语言内部按名称）。"""

    def run(self):
        self.window.run_command("sort_tabs", {"by": "syntax"})
