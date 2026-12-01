import sys,re
msg=open(sys.argv[1]).read(); extra=sys.argv[2] if len(sys.argv)>2 else ""
# cut everything from the fenced test-plan block (with or without heading) to the end
i=msg.find("## Test Plan")
if i<0: i=msg.find("```\npython3 utils/check.py")
head=msg[:i].rstrip()+"\n\n"
tp='''## Test Plan

```
python3 utils/check.py skills
python3 utils/check.py --fast
uv tool install "git+https://github.com/amd/skillscope@v0.1.3"
skillscope structural --skills-dir .claude/skills/cuda-to-rocm --skill-files skill-card.md --skill-sections Description,Owner,License
```

All run on this branch and on main `a4575981`. `skills` and skillscope structural pass.'''+extra+''' `--fast` passes except `gh-guard` and `readme`, which fail the same way on main in that environment.

Authored with Claude Code.
'''
open(sys.argv[1],'w').write(head+tp)
