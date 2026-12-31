"""The same ShopLite pipeline in pandas, to compare with PySpark (run on the same machine)."""
import glob, time
import pandas as pd

t = time.time()
o = pd.concat([pd.read_json(f, lines=True, convert_dates=False) for f in sorted(glob.glob("data/orders/*.json"))])
o["status"] = o["status"].str.strip().str.lower()
o = o.drop_duplicates()
o = o.sort_values("updated_at").drop_duplicates("order_id", keep="last")
clean = o[(o["quantity"] > 0) & o["customer_id"].notna()]
c = pd.read_csv("data/customers.csv")
c["city"] = c["city"].str.strip().str.title().replace({"Bangalore": "Bengaluru"}).fillna("Unknown")
p = pd.read_csv("data/products.csv")
s = (clean[clean["status"] != "cancelled"]
     .merge(p, on="product_id").merge(c, on="customer_id", how="left"))
s["revenue"] = s["quantity"] * s["price"]
city = s.groupby("city")["revenue"].sum().sort_values(ascending=False)
secs = time.time() - t
print(len(o), "orders,", len(clean), "clean,", len(s), "sales")
print("total revenue:", int(s["revenue"].sum()))
print(city.head(3).to_string())
print(f"{secs:.2f} seconds, {o.memory_usage(deep=True).sum() / 1024:.0f} KB in memory")
