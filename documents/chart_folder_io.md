# Chart resources

Custom Gimmicks uses the CSM Chart Resources API during play. It reads the same chart files from a local folder or a Play Once memory source. If CSM is absent, Custom Gimmicks uses its normal disk readers.

Use `global.csm_chart_resources.active(chart_id)` to get the source for a new chart reader. Read files by relative path. A missing file in a memory source does not cause a disk lookup.
