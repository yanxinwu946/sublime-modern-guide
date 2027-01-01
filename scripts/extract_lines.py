"""
按正则提取、删除、去重、排序行。

选中一段文本 → 命令面板执行 "Extract Lines" → 输入正则 → 选模式 → 结果输出到新文件。

只用标准库 re，放到 Packages/User/ 下重启即可。
"""

import re

import sublime
import sublime_plugin

MODES = [
    ("提取匹配行，去重并排序", {"invert": False, "dedupe": True, "sort": True}),
    ("提取匹配行，保留原始顺序", {"invert": False, "dedupe": False, "sort": False}),
    ("删除匹配行，去重并排序", {"invert": True, "dedupe": True, "sort": True}),
]


class ExtractLinesCommand(sublime_plugin.WindowCommand):
    def run(self, pattern=None):
        self.view = self.window.active_view()
        if self.view is None:
            sublime.status_message("没有活动视图")
            return

        self.source = self._get_text(self.view)
        if not self.source.strip():
            sublime.status_message("没有选中内容")
            return

        if pattern:
            self._apply(pattern)
        else:
            self.window.show_input_panel(
                "正则（提取哪些行）：",
                r".*",
                self._apply,
                None,
                None,
            )

    @staticmethod
    def _get_text(view):
        selected = "".join(view.substr(r) for r in view.sel())
        if selected.strip():
            return selected
        # 没有选区时取整个文件
        return view.substr(sublime.Region(0, view.size()))

    def _apply(self, pattern):
        try:
            regex = re.compile(pattern)
        except re.error as exc:
            sublime.error_message("正则无效：{}".format(exc))
            return

        self.pattern = pattern
        self.window.show_quick_panel(
            [label for label, _ in MODES],
            self._on_mode,
        )

    def _on_mode(self, index):
        if index < 0:
            return

        options = MODES[index][1]
        regex = re.compile(self.pattern)
        lines = self.source.splitlines()

        if options["invert"]:
            result = [line for line in lines if not regex.search(line)]
        else:
            result = [line for line in lines if regex.search(line)]

        if options["dedupe"]:
            seen = set()
            deduped = []
            for line in result:
                key = line.strip()
                if key and key not in seen:
                    seen.add(key)
                    deduped.append(line)
            result = deduped

        if options["sort"]:
            result.sort()

        output = "\n".join(result)
        new_view = self.window.new_file()
        new_view.set_scratch(True)
        new_view.set_name("extract: {}".format(self.pattern))
        new_view.run_command("insert", {"characters": output})
        sublime.status_message("提取 {} 行".format(len(result)))


class ExtractIpsCommand(sublime_plugin.WindowCommand):
    """提取 IPv4 的快捷入口，省得每次手写正则。"""

    def run(self):
        self.window.run_command(
            "extract_lines",
            {"pattern": r"\b(?:\d{1,3}\.){3}\d{1,3}\b"},
        )
