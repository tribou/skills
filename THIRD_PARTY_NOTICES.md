# Third-party notices

Skills in `.agents/skills/` are copies that `npx skills add` made. It copies only the skill folder, so each upstream license is kept here. `third-party-skills.lock.json` records the source, path, commit and hash of each copy. Run `scripts/npx-skills` instead of `npx skills` to add or update one; it names the lock `skills-lock.json` only while npx skills runs, because npx skills does not re-export copies that a source repo's `skills-lock.json` lists.

## security-review

Source: https://github.com/github/awesome-copilot, `skills/security-review`, commit `43a11657b19afaa96568f4736a14f80583b8f583`. License: MIT.

```text
MIT License

Copyright GitHub, Inc.

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.```
