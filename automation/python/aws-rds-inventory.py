#!/usr/bin/env python3
"""Read-only inventory of RDS DB instances and clusters across the configured AWS account/region."""
import argparse, csv, boto3

def main():
    p = argparse.ArgumentParser()
    p.add_argument("--region", required=True)
    p.add_argument("--output", default="rds-inventory.csv")
    a = p.parse_args()
    rds = boto3.client("rds", region_name=a.region)
    rows = []
    for page in rds.get_paginator("describe_db_instances").paginate():
        for db in page.get("DBInstances", []):
            rows.append({
                "resource_type": "db-instance", "identifier": db.get("DBInstanceIdentifier"),
                "engine": db.get("Engine"), "engine_version": db.get("EngineVersion"),
                "class": db.get("DBInstanceClass"), "status": db.get("DBInstanceStatus"),
                "multi_az": db.get("MultiAZ"), "storage_gib": db.get("AllocatedStorage"),
                "endpoint": (db.get("Endpoint") or {}).get("Address"),
                "az": db.get("AvailabilityZone")
            })
    for page in rds.get_paginator("describe_db_clusters").paginate():
        for c in page.get("DBClusters", []):
            rows.append({
                "resource_type": "db-cluster", "identifier": c.get("DBClusterIdentifier"),
                "engine": c.get("Engine"), "engine_version": c.get("EngineVersion"),
                "class": "", "status": c.get("Status"), "multi_az": "",
                "storage_gib": "", "endpoint": c.get("Endpoint"), "az": c.get("AvailabilityZones")
            })
    fields = ["resource_type","identifier","engine","engine_version","class","status","multi_az","storage_gib","endpoint","az"]
    with open(a.output, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=fields); w.writeheader(); w.writerows(rows)
    print(f"Wrote {len(rows)} resources to {a.output}")

if __name__ == "__main__":
    main()
