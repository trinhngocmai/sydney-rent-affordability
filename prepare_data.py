"""
Sydney rents: data preparation

Builds the two CSV files that are loaded into MySQL:
  data/sydney_rents_raw.csv   every NSW rental bond lodged, Jan 2021 to Nov 2026
  data/sydney_postcodes.csv   Greater Sydney postcodes with region and main area

No bond values are changed or removed here. All cleaning is done in SQL.

Setup:  pip install pandas openpyxl
Run:    python prepare_data.py   (about 4 minutes)

Sources (CC BY 4.0):
  NSW Fair Trading, rental bond lodgement data
  Australian Bureau of Statistics, ASGS Edition 3 allocation files
"""

from pathlib import Path
from urllib.request import Request, urlopen

import pandas as pd


# Settings

DATA = Path("data")
SOURCE = DATA / "source"

NSW_URL = "https://www.nsw.gov.au/sites/default/files/noindex/"
ABS_URL = (
    "https://www.abs.gov.au/statistics/standards/"
    "australian-statistical-geography-standard-asgs/edition-3-july-2021-june-2026/"
    "access-and-downloads/allocation-files/"
)

BOND_FILES = {
    "2021": "2023-11/Rental-bond-lodgements-year-2021.xlsx",
    "2022": "2023-11/RentalBond_Lodgements_Year_2022.xlsx",
    "2023": "2024-05/RentalBond_Lodgements_Year_2023.xlsx",
    "2024": "2025-01/rental-bond-lodgements-year-2024_1.xlsx",
    "2025": "2026-01/rentalbond_lodgements_year_2025.xlsx",
    "2026-01": "2026-02/rentalbond_lodgements_january_2026.xlsx",
    "2026-02": "2026-03/rentalbond_lodgements_february_2026.xlsx",
    "2026-03": "2026-04/rentalbond_lodgements_march_2026.xlsx",
    "2026-04": "2026-05/rentalbond_lodgements_april_2026.xlsx",
    "2026-05": "2026-06/rentalbond_lodgements_may_2026.xlsx",
    "2026-06": "2026-07/rentalbond_lodgements_june_2026.xlsx",
    "2026-07": "2026-08/rentalbond_lodgements_july_2026.xlsx",
    "2026-08": "2026-09/rentalbond_lodgements_august_2026.xlsx",
    "2026-09": "2026-10/rentalbond_lodgements_september_2026.xlsx",
    "2026-10": "2026-11/rentalbond_lodgements_october_2026.xlsx",
    "2026-11": "2026-12/rentalbond_lodgements_november_2026.xlsx",
}

BOND_COLUMNS = ["lodgement_date", "postcode", "dwelling_type", "bedrooms", "weekly_rent"]


# Download

def download(url, filename):
    path = SOURCE / filename
    if not path.exists():
        print(f"Downloading {filename}")
        request = Request(url, headers={"User-Agent": "Mozilla/5.0"})
        with urlopen(request) as response:
            path.write_bytes(response.read())
    return path


# Combine the bond files

def build_bonds():
    tables = []
    for period, link in BOND_FILES.items():
        path = download(NSW_URL + link, f"bonds_{period}.xlsx")
        table = pd.read_excel(path, skiprows=2, dtype=str, keep_default_na=False)
        table.columns = BOND_COLUMNS
        table.insert(0, "source_file", period)
        print(f"{period}: {len(table):,} rows")
        tables.append(table)

    bonds = pd.concat(tables, ignore_index=True)
    bonds["lodgement_date"] = bonds["lodgement_date"].str[:10]
    return bonds


# Check the combined file

def check_bonds(bonds):
    dates = pd.to_datetime(bonds["lodgement_date"], format="%Y-%m-%d")
    in_period = [d.startswith(p) for d, p in zip(bonds["lodgement_date"], bonds["source_file"])]

    assert all(in_period), "A bond is dated outside its file's period"
    assert dates.dt.to_period("M").nunique() == 71, "A month is missing"
    assert bonds["postcode"].str.fullmatch(r"\d{4}").all(), "Invalid postcode found"
    assert (bonds != "").all().all(), "Blank value found"


# Build the Sydney postcode list

def build_postcodes():
    blocks = pd.read_excel(
        download(ABS_URL + "MB_2021_AUST.xlsx", "MB_2021_AUST.xlsx"),
        dtype=str,
        usecols=["MB_CODE_2021", "MB_CATEGORY_2021", "SA2_NAME_2021", "SA4_NAME_2021",
                 "GCCSA_NAME_2021", "STATE_NAME_2021"],
    )
    postcodes = pd.read_excel(
        download(ABS_URL + "POA_2021_AUST.xlsx", "POA_2021_AUST.xlsx"),
        dtype=str,
        usecols=["MB_CODE_2021", "POA_CODE_2021"],
    )

    homes = blocks[
        (blocks["STATE_NAME_2021"] == "New South Wales")
        & (blocks["MB_CATEGORY_2021"] == "Residential")
    ].merge(postcodes, on="MB_CODE_2021")
    homes["in_sydney"] = homes["GCCSA_NAME_2021"] == "Greater Sydney"

    def most_common(values):
        return values.value_counts().index[0]

    summary = homes.groupby("POA_CODE_2021").agg(
        sydney_share=("in_sydney", "mean"),
        region=("SA4_NAME_2021", most_common),
        main_area=("SA2_NAME_2021", most_common),
    )
    sydney = summary[summary["sydney_share"] > 0.5].drop(columns="sydney_share")
    sydney["region"] = sydney["region"].str.replace("Sydney - ", "", regex=False)
    return sydney.rename_axis("postcode").reset_index()


# Run

if __name__ == "__main__":
    SOURCE.mkdir(parents=True, exist_ok=True)

    bonds = build_bonds()
    check_bonds(bonds)
    bonds.to_csv(DATA / "sydney_rents_raw.csv", index=False, lineterminator="\n")
    print(f"Saved {len(bonds):,} bonds")

    sydney = build_postcodes()
    sydney.to_csv(DATA / "sydney_postcodes.csv", index=False, lineterminator="\n")
    print(f"Saved {len(sydney)} Sydney postcodes")
