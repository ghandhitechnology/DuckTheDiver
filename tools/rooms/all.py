"""Writes every room again."""
import glob
import os
import runpy

here = os.path.dirname(os.path.abspath(__file__))
for file in sorted(glob.glob(os.path.join(here, "*.py"))):
    if os.path.basename(file) not in ("kit.py", "all.py"):
        runpy.run_path(file)
