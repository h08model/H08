#!/bin/sh
############################################################
#to   prepare MLIT discharge data from the annual table (option 1)
############################################################
# Job
############################################################
if [ "$MLIT_CONFIGURED" != 1 ]; then
  echo "Run prep_discharge_MLIT_select.sh to set the options." >&2
  exit 1
fi

set -e

if [ ! -d "$DIROBSD" ]; then mkdir -p "$DIROBSD"; fi
if [ ! -d "$DIROBSM" ]; then mkdir -p "$DIROBSM"; fi
if [ ! -d "$DIRLST" ]; then mkdir -p "$DIRLST"; fi

TMP=temp.mlit.$$
PAGE=$TMP.html
ROWS=$TMP.rows
OUTPUT=$TMP.txt
trap 'rm -f "$PAGE" "$ROWS" "$OUTPUT"' 0 HUP INT TERM

echo "ID Name RIV LON(OBS) LAT(OBS) AREA(OBS) LON(H08) LAT(H08) AREA(H08) MLIT_ID" > "$STNLST"

NUM=1
for STN in $STNS; do
  STNINFO=`echo "$STN" | sed -e "s/(/ /g" -e "s/)/ /g"`
  STNNAME=`echo "$STNINFO" | awk '{print $1}'`
  RIVNAME=`echo "$STNINFO" | awk '{print $2}'`
  STNID=`echo "$STNINFO" | awk '{print $3}'`

  NUM=`printf "%02d\n" "$NUM"`
  LONDMS=`echo "$STNLON" | awk -v n=$NUM '{print $n}'`
  LATDMS=`echo "$STNLAT" | awk -v n=$NUM '{print $n}'`
  AREA=`echo "$STNAREA" | awk -v n=$NUM '{print $n}'`
  if [ "$LONDMS" = "-" -o "$LATDMS" = "-" -o "$AREA" = "-" ]; then
    echo "Set STNLON, STNLAT, and STNAREA for station $NUM before running." >&2
    exit 1
  fi
  LONOBS=`echo "$LONDMS" | awk -F: '{printf("%12.4f",$1+$2/60+$3/3600)}'`
  LATOBS=`echo "$LATDMS" | awk -F: '{printf("%12.4f",$1+$2/60+$3/3600)}'`
  AREAOBS=`echo "$AREA" | awk '{printf("%.2fE+06",$1)}'`

  # Locate the H08 grid cell and calculate its upstream area.
  L=`htid $ARG lonlat $LONOBS $LATOBS | awk '{print $3}'`
  LONH08=`htid $ARG l $L | awk '{print $1}'`
  LATH08=`htid $ARG l $L | awk '{print $2}'`
  TEMP=temp${SUF}
  htcatchment $ARG lonlat $FLWDIR $RIVSEQ $RIVNUM $TEMP $LONH08 $LATH08 > /dev/null
  htmask $ARG $GRDARA $TEMP eq 1 $TEMP
  AREAH08=`htstat $ARG sum $TEMP | awk '{print $1}'`

  echo $NUM $STNNAME $RIVNAME $LONOBS $LATOBS $AREAOBS \
      $LONH08 $LATH08 $AREAH08 $STNID >> "$STNLST"

  OBSTXT=${RGN}${VER}000000${NUM}.txt
  OBS=$DIROBSD/$OBSTXT
  : > "$OUTPUT"
  YR=$YEARMIN
  while [ $YR -le $YEARMAX ]; do
    URL="https://www1.river.go.jp/search/data-view/$STNID/H08?from=$YR"
    if ! curl -fsSL "$URL" -o "$PAGE"; then
      echo "Could not retrieve $URL" >&2
      exit 1
    fi

    # Extract the date and discharge values embedded in the annual page.
    sed 's/\\\"/"/g' "$PAGE" |
      grep -oE '"val_date":"[0-9]{4}/[0-9]{2}/[0-9]{2}","val_data":"[^"]*"' |
      sed -E 's/"val_date":"([0-9]{4})\/([0-9]{2})\/([0-9]{2})","val_data":"([^"]*)"/\1 \2 \3 \4/' \
        > "$ROWS"

    # Output every calendar day; missing values are represented by -9999.
    if ! awk -v year="$YR" '
      {
        if ($1 != year) {
          print "Unexpected year in page data: " $1 > "/dev/stderr"
          invalid=1
          next
        }
        key=sprintf("%02d/%02d",$2,$3)
        value[key]=$4
        count++
      }
      END {
        if (invalid) {
          exit 1
        }
        if (count==0) {
          print "No daily data for " year "; filling with -9999" > "/dev/stderr"
        }
        for (month=1; month<=12; month++) {
          days=31
          if (month==4 || month==6 || month==9 || month==11) days=30
          if (month==2) {
            days=28
            if (year%400==0 || (year%4==0 && year%100!=0)) days=29
          }
          for (day=1; day<=days; day++) {
            key=sprintf("%02d/%02d",month,day)
            flow=(key in value) ? value[key] : "-9999"
            if (flow=="" || flow=="-" || flow+0==-9999) {
              flow="-9999"
            } else {
              flow=sprintf("%.2f",flow)
            }
            printf "%04d %d %d %s\n",year,month,day,flow
          }
        }
      }
    ' "$ROWS" >> "$OUTPUT"
    then
      exit 1
    fi
    YR=`expr $YR + 1`
  done

  mv "$OUTPUT" "$OBS"
  # Convert daily discharge to monthly averages, matching ver2.
  httimetxt "${OBS}DY" "${DIROBSM}/${OBSTXT}MO" > /dev/null
  NUM=`expr $NUM + 1`
done
