# Run by Ash on his own laptop. Files one issue on lambdaclass/ethlambda. No paid API use.
$title = 'PQ leaf record: a missing or older `pq_signed_leaves.bin` is accepted, and the key signs again at leaves it already used'
$found = gh issue list -R lambdaclass/ethlambda --state all --search 'pq_signed_leaves missing older in:title' --json url --jq '.[].url'
if ($found) { Write-Host "Issue already filed: $found" } else {
$body = @'
Tested on `pq-devnet-5` at d4e4860.

`LeafRecord::open` reads a missing file as an empty record, and `claim_all` starts a key it has no entry for at the key's first leaf. So if `pq_signed_leaves.bin` is lost (validators dir moved or restored without it, file deleted) or replaced by an older copy (backup restore, snapshot rollback), the next start succeeds, logs `Opened the PQ leaf record keys=0` at info, and hands out leaves that already carry a signature, for different roots.

The BLS side of the same client is stricter: a key with no slashing-protection record is refused at startup unless `--init-slashing-protection` is passed. The leaf record has no equivalent, although the slashing-protection database next to it can show that the key has signed before.

Repro (one unit test, in `crates/validator/src/pq.rs`'s test module):

```
cargo test -p ethlambda-validator --lib repro_lost_or_rolled_back -- --nocapture
ROLLBACK: leaf Some(2) claimed again for another root
LOSS: leaves [0, 1, 2] claimed again for other roots
```

The test:

```rust
    /// the leaf record file is lost (deleted, or the
    /// validators dir restored without it) and a rollback to an older copy.
    /// Either way the next start hands the key leaves it already signed at.
    #[test]
    fn repro_lost_or_rolled_back_leaf_record_reuses_leaves() {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join(LEAF_RECORD_FILE);
        let key = [9; 48];
        let (mut record, _) = LeafRecord::open(&path).unwrap();
        let first: Vec<u64> = record
            .claim_all(&[claim(key, 1), claim(key, 2)])
            .into_iter()
            .map(Result::unwrap)
            .collect();
        assert_eq!(first, vec![0, 1]);
        let backup = std::fs::read(&path).unwrap();
        assert_eq!(record.claim_all(&[claim(key, 3)])[0].as_ref().ok(), Some(&2));
        drop(record);

        // (a) rollback: an older copy of the file is put back.
        std::fs::write(&path, &backup).unwrap();
        let (mut record, kept) = LeafRecord::open(&path).unwrap();
        assert_eq!(kept, 1);
        let again = record.claim_all(&[claim(key, 0xAA)])[0].as_ref().ok().copied();
        println!("ROLLBACK: leaf {again:?} claimed again for another root");
        assert_eq!(again, Some(2));
        drop(record);

        // (b) loss: the file is gone; the start succeeds and begins at leaf 0.
        std::fs::remove_file(&path).unwrap();
        let (mut record, kept) = LeafRecord::open(&path).unwrap();
        assert_eq!(kept, 0);
        let again: Vec<u64> = record
            .claim_all(&[claim(key, 0xBB), claim(key, 0xCC), claim(key, 0xDD)])
            .into_iter()
            .map(Result::unwrap)
            .collect();
        println!("LOSS: leaves {again:?} claimed again for other roots");
        assert_eq!(again, vec![0, 1, 2]);
    }
```

How bad: it needs an operator or storage event, not an attacker. Each event puts two signatures on a leaf. With leanVM's parameters (V=42, W=3, target sum 195) I count the work to forge a third message at such a leaf at a median of about 2^54 hash calls (lowest of 400 random pairs: 2^45); three signatures on one leaf bring it to about 2^38. So one event is not a practical break, repeated ones get there.

For comparison, Lighthouse's `pq-devnet-2` branch keeps leaves as rows in the slashing-protection database itself (`reserve_xmss_leaf`), so a key without a record is refused the usual way; its leaves were still slot-assigned there, so a lost database could not land on an old leaf. Since EIP-8530 the leaf is a free counter, which is what makes a lost or older counter file matter.

Ideas, in order of cost:
1. Refuse to start when a loaded PQ key has slashing-protection history but no entry in the leaf record, unless an explicit flag (like `--init-slashing-protection`) says the key is new. Covers loss.
2. Keep each key's high-water leaf in the slashing-protection database as well and refuse when the two disagree. Covers a rollback of one of the two files (EIP-8310: "detect a high-water regression and refuse").
3. A rollback of the whole directory needs an outside witness (clock floor, beacon node, or the interchange fields from #1013).

Happy to send a PR for 1 and 2 if you want them. Related: #1003, #1017 (record not open for imported keys), #1013 (interchange).

I found this while testing how signers keep one-time-signature state across crashes, restores and copies; an AI model helped me read the code, and I ran the test above myself.
'@
$f = Join-Path $env:TEMP 'ethlambda-leaf-record-issue.md'
[IO.File]::WriteAllText($f, $body, (New-Object Text.UTF8Encoding $false))
gh issue create -R lambdaclass/ethlambda --title $title --body-file $f
}
