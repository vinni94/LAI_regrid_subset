#!/bin/bash

inputDir="/staging/leuven/stg_00024/l_data/obs_satellite/COPERNICUS_LAI"
outputDir="./LAI_CA_subset"
mkdir -p "$outputDir"

minLat=30.
maxLat=46.
minLon=-130.
maxLon=-106.

find "$inputDir" -type f -name 'c_gls_LAI-RT6*_GLOBE_*.nc' | while read infile; do
    base=$(basename "$infile")
    
    # Extract year using regex
    # Matches the first 4-digit number after "RT6_"
    if [[ "$base" =~ RT6_([0-9]{4}) ]]; then
        year="${BASH_REMATCH[1]}"
        
        # Only process years 2015-2019
        if [ "$year" -ge 2015 ] && [ "$year" -le 2019 ]; then
            outfile="$outputDir/LAI_CA_${base}"
            echo "Subsetting $infile (year $year) --> $outfile"
            
            ncks -O -d lat,$minLat,$maxLat -d lon,$minLon,$maxLon -v LAI "$infile" "$outfile"
        fi
    else
        echo "WARNING: Could not extract year from $base"
    fi
done

echo "All files between 2015-2019 subsetted!"

