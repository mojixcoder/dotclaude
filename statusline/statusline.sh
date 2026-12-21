#!/usr/bin/env bash
# Claude Code status line, one row:
#   model │ effort │ context window │ 5h usage │ 7d usage
# Uses the most detailed layout that fits. Claude Code sets COLUMNS and needs four
# of them for its own spacing.
exec jq -r --argjson width "$((${COLUMNS:-1000} - 4))" '
def color($c): "\u001b[\($c)m\(.)\u001b[0m";
# The emoji takes two columns.
def visible_length: gsub("\u001b\\[[0-9;]*m"; "") | gsub("🔄"; "xx") | length;
def repeat_str($n): . as $s | [range($n) | $s] | join("");
def left: ([. - now, 0] | max / 60 | floor) as $m
  | if $m >= 1440 then "\($m / 1440 | floor)d \($m % 1440 / 60 | floor)h"
    elif $m >= 60 then "\($m / 60 | floor)h \($m % 60)m" else "\($m)m" end;
# Input: a percentage or null. Only 0% looks empty and only 100% looks full.
def bar($name; $cells):
  if . == null then "\($name) " + ("░" | repeat_str($cells) | color(2)) + " --"
  else floor as $p
    | (if $p >= 100 then $cells elif $p <= 0 then 0
       else [[($p * $cells / 100 | round), 1] | max, $cells - 1] | min end) as $n
    | (if $p >= 80 then 31 elif $p >= 50 then 33 else 32 end) as $c
    | "\($name) " + ("█" | repeat_str($n) | color($c))
      + ("░" | repeat_str($cells - $n) | color(2)) + " \($p)%"
  end;
def limit($name; $cells; $resets): (.used_percentage | bar($name; $cells))
  + (if $resets and .resets_at then " 🔄 \(.resets_at | left)" else "" end);
def row($cells; $resets):
  (.context_window // {}) as $ctx
  | ($ctx.context_window_size // 0) as $size
  | [
      (.model.display_name // "?" | color("1;36")),
      (.effort.level // empty | "\(.) effort"),
      (if $size > 0 then ($ctx.total_input_tokens // 0) * 100 / $size else null end
        | bar("context"; $cells)),
      (.rate_limits.five_hour // {} | limit("5h"; $cells; $resets)),
      (.rate_limits.seven_day // {} | limit("7d"; $cells; $resets))
    ] | join(" │ ");
[row(10; true), row(5; true), row(10; false), row(5; false)]
| (map(select(visible_length <= $width)) | first) // last'
