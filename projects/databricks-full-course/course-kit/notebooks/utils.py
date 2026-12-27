from pyspark.sql import functions as F

def clean_city(col):
    """Trim, fix capitals, map Bangalore -> Bengaluru, NULL -> Unknown."""
    c = F.initcap(F.trim(F.col(col) if isinstance(col, str) else col))
    return (F.when(c.isNull(), "Unknown")
             .when(c == "Bangalore", "Bengaluru")
             .otherwise(c))
