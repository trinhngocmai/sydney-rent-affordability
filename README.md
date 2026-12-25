# Where can you still afford to rent in Sydney?

If you have a set weekly budget, where in Sydney can you still rent, and where is that disappearing fastest? I used 1.2 million new leases from 2021 to 2026 to find out.

**[Open the interactive dashboard](https://public.tableau.com/app/profile/mai.trinh5443/viz/WherecanyoustillaffordtorentinSydney/Sydneyrents)**: set your own budget, dwelling type and bedrooms.

![Dashboard](dashboard.png)

## Key findings

For 2-bedroom flats at $600 a week:

- **The affordable share fell from 73% to 16%** of new leases between 2021 and 2026.
- **Median rent rose 64%**, from $500 to $820. The biggest jump was 25% in 2023.
- **Some suburbs went from affordable to almost out of reach.** In Castle Hill, the share fell from 98% to 2%.
- **What is left is mostly in the west and south-west**, such as Minto, St Clair and Mount Druitt.

## Tools

- **MySQL**: cleaning and analysis
- **Tableau Public**: interactive dashboard
- **Python (pandas)**: combining the 16 source files

## Method

1. Combined 16 government files into 1.93 million rows.
2. Kept flats, houses and townhouses with 1 to 5 bedrooms and rent of $100 to $5,000 a week.
3. Matched postcodes to official Greater Sydney boundaries, leaving out the Central Coast. This left 1.22 million leases.
4. Compared like with like: the same dwelling type and bedrooms, and January to November in every year.
5. Used medians, so a few very expensive homes don't skew the result, and ranked only postcodes with at least 30 leases.

## Files

| File | What it does |
|---|---|
| `prepare_data.py` | Downloads and combines the source files |
| `setup.sql` | Loads, cleans and checks the data |
| `analysis.sql` | Five queries behind the findings |

To run it: run `prepare_data.py`, update the two file paths in `setup.sql`, then run `setup.sql` and `analysis.sql`.

## Limitations

- Covers new leases only, not what existing tenants pay.
- Rents are not adjusted for inflation.
- The data has no lease ID, so I kept identical rows because I couldn't confirm they were duplicates.

## Data

- Rental bond lodgements: NSW Fair Trading, © State of New South Wales, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)
- Postcode boundaries: Australian Bureau of Statistics, ASGS Edition 3, CC BY 4.0