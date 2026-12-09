"""
Remove rows where Company, Company Score, or Location is empty (using pandas).

Usage:
    python remove_empty_rows.py input.csv output.csv
"""
import sys

import pandas as pd

REQUIRED = ["Company", "Company Score", "Location"]


def main():
    if len(sys.argv) != 3:
        print(__doc__)
        sys.exit(1)

    in_path, out_path = sys.argv[1], sys.argv[2]

    # sep=None lets pandas detect commas or tabs automatically
    df = pd.read_csv(in_path, sep=None, engine="python", dtype=str, encoding="utf-8-sig")

    # Treat whitespace-only cells as empty
    df[REQUIRED] = df[REQUIRED].replace(r"^\s*$", pd.NA, regex=True)

    cleaned = df.dropna(subset=REQUIRED)

    # Write back using the same delimiter as the input
    sep = "\t" if "\t" in open(in_path, encoding="utf-8-sig").readline() else ","
    cleaned.to_csv(out_path, index=False, sep=sep)

    print(f"Read {len(df)} rows, kept {len(cleaned)}, removed {len(df) - len(cleaned)}.")


if __name__ == "__main__":
    main()