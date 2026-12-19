# Run by Ash on his own laptop. Creates an empty public repo and files one HydroErr issue. No paid API use.
$repo = 'let-the-dreamers-rise/oracle-split'
gh repo view $repo *> $null
if ($LASTEXITCODE -ne 0) { gh repo create $repo --public --description 'Spec-blind, provenance-tagged test oracles for research software' ; Write-Host "Created $repo" } else { Write-Host "$repo already exists" }

$title = 'Several metrics differ from their documented formulas (mapd, log metrics, mean_var, H7/H8, acc, sc)'
$found = gh issue list -R BYU-Hydroinformatics/HydroErr --state all --search 'documented formulas in:title' --json url --jq '.[].url'
if ($found) { Write-Host "HydroErr issue already filed: $found" } else {
$body = @'
Hi, and thanks for HydroErr. We've been testing metric libraries against their own docstrings,
and in HydroErr 2.1.0 (master at 5a63b43) a few functions return values that don't match the
formula in their docstring. In some cases the code may be what you intended and only the doc
needs a change. We'd rather ask than guess, so here is the list with a small repro.

```python
import numpy as np, HydroErr.HydroErr as he
s = np.array([5, 7, 9, 2, 4.5, 6.7]); o = np.array([4.7, 6, 10, 2.5, 4, 6.8])

# 1. mapd: the doc says 100% * sum|S-O| / sum|O|, but the code returns the fraction
print(he.mapd(s, o), 100 * np.sum(np.abs(s - o)) / np.sum(np.abs(o)))  # 0.1 vs 10.0

# 2. male/mle/msle/h10_*: the doc says ln(S/O), the code uses log1p(S) - log1p(O),
#    so the result depends on units
print(he.male(s, o), he.male(s * 1000, o * 1000), np.mean(np.abs(np.log(s / o))))  # 0.090, 0.113, 0.113
print(he.mle(s, o), np.mean(np.log(s / o)))  # +0.0030 vs -0.0016 (opposite sign)

# 3. mean_var: the doc says var(ln O) - var(ln S)
print(he.mean_var(s, o), np.var(np.log(o)) - np.var(np.log(s)))  # +0.0104 vs -0.0422

# 4. h7/h8: the doc says min(O_i, S_i) / max(O_i, S_i) per element; the code uses
#    np.min/np.max of S/O over the whole array
print(he.h7_mhe(s, o), np.mean((s - o) / np.minimum(o, s)))  # 0.0085 vs -0.0034

# 5. acc: a perfect simulation gives (n-1)/n, not 1 (ddof=1 std with a 1/n mean)
x = np.array([1., 2, 3, 4, 5]); print(he.acc(x, x))  # 0.8

# 6. sc (and sa, sga): no clip before arccos, so identical series can give NaN
y = np.array([6.9, 4.0, 1.4, 7.2, 5.3, 3.2]); print(he.sc(y, y))  # nan (434 of 2000 random 1-decimal series)

# 7. mb_r: the documented range is 0 <= R < 1, but values below 0 occur
print(he.mb_r(np.array([1., 2, 3]), np.array([3., 2, 1])))  # -0.5
```

Smaller doc-only things: the H2 RMSHE docstring shows the H1 mean formula, kge's `s` parameter
is described as "An array of simulated data", and `func` is public and documented as mean
variance.

Note on the tests: `tests/test_hydroerr.py` asserts the current outputs (for example
test_mapd = 0.0999... and test_acc = 0.8013...). Whichever side you decide is correct, those
expected values would move with it.

Happy to send a PR for whichever direction you prefer: fix the code, or document the log1p and
fraction conventions. These were found with a small tool that writes checks from docstrings
only, and an AI model helped write those checks. Every item above was confirmed by hand against
the source.
'@
$f = Join-Path $env:TEMP 'hydroerr-issue.md'
[IO.File]::WriteAllText($f, $body, (New-Object Text.UTF8Encoding $false))
gh issue create -R BYU-Hydroinformatics/HydroErr --title $title --body-file $f
}
