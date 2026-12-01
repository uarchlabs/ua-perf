#! /usr/bin/env bash

rm -f ho.md
echo "We are resuming a session for the RVA23 Co-Design" > ho.md
echo "Performance model ua-perf" >> ho.md
echo "This is session -$1"       >> ho.md
# -------------------------------------------------------------
echo "" >> ho.md
echo "I have attached the following " >> ho.md
echo "- planning/PROJECT_CORE.md"     >> ho.md
echo "- planning/PROJECT_STATUS.md"   >> ho.md
echo "- CLAUDE.md"                    >> ho.md
echo "- templates/TASK_TEMPLATE.md"   >> ho.md
echo "All experiment files need to follow the task template exactly. " >> ho.md
# -------------------------------------------------------------
echo "" >> ho.md
echo "The development roadmap at file path: " >> ho.md
echo "- planning/ua_perf_roadmap.md" >> ho.md
# -------------------------------------------------------------
echo "" >> ho.md
echo "The PA session hand off file path: " >> ho.md
echo "- pa_handoffs/perf_session_handoff-$1.md"     >> ho.md
## -------------------------------------------------------------
echo "" >> ho.md
echo "You are required to read every single line of the content" >> ho.md
echo "You are required acknowledge that you have complied." >> ho.md
## -------------------------------------------------------------
echo "" >> ho.md
cat planning/PROJECT_CORE.md          >> ho.md
cat planning/PROJECT_STATUS.md        >> ho.md
cat CLAUDE.md                         >> ho.md
cat templates/TASK_TEMPLATE.md        >> ho.md
cat planning/ua_perf_roadmap.md       >> ho.md
cat pa_handoffs/perf_session_handoff-$1.md >> ho.md
