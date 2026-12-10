#!/bin/sh
############################################################
#to   prepare MLIT discharge data from CSV (option 2)
############################################################
# Job
############################################################
if [ "$MLIT_CONFIGURED" != 1 ]; then
  echo "Run prep_discharge_MLIT_select.sh to set the options." >&2
  exit 1
fi

set -e

# Unpack downloaded station archives; remove each only after successful extraction.
for ZIP in "$DIROBS"/qd*.zip; do
  [ -f "$ZIP" ] || continue
  unzip -o "$ZIP" -d "$DIROBS"
  rm "$ZIP"
done

# Unpack yearly archives in each station's qd directory and keep those ZIPs.
for ZIP in "$DIROBS"/*/qd/*.zip; do
  [ -f "$ZIP" ] || continue
  ZIPDIR=`dirname "$ZIP"`
  unzip -o "$ZIP" -d "$ZIPDIR"
done

if [ ! -d $DIROBSD ]; then mkdir -p $DIROBSD; fi
if [ ! -d $DIROBSM ]; then mkdir -p $DIROBSM; fi
if [ ! -d $DIRLST  ]; then mkdir -p $DIRLST ; fi
echo "ID Name RIV LON(OBS) LAT(OBS) AREA(OBS) LON(H08) LAT(H08) AREA(H08) MLIT_ID" > $STNLST

NUM=1
for STN in $STNS; do
  echo $STN > temp.txt
  STNNAME=`sed -e "s/(/ /g" temp.txt | sed -e "s/)/ /g" | awk '{print $1}'`
  RIVNAME=`sed -e "s/(/ /g" temp.txt | sed -e "s/)/ /g" | awk '{print $2}'`
  STNID=`sed -e "s/(/ /g" temp.txt | sed -e "s/)/ /g" | awk '{print $3}'`

  NUM=`printf "%02d\n" $NUM`
  LONDMS=`echo $STNLON | awk -v n=$NUM '{print $n}'`
  LATDMS=`echo $STNLAT | awk -v n=$NUM '{print $n}'`
  AREA=`echo $STNAREA | awk -v n=$NUM '{print $n}'`
  if [ "$LONDMS" = "-" -o "$LATDMS" = "-" -o "$AREA" = "-" ]; then
    echo "Set STNLON, STNLAT, and STNAREA for station $NUM before running." >&2
    exit 1
  fi
  LONOBS=`echo $LONDMS | awk -F: '{printf("%12.4f",$1+$2/60+$3/3600)}'`
  LATOBS=`echo $LATDMS | awk -F: '{printf("%12.4f",$1+$2/60+$3/3600)}'`
  AREAOBS=`echo $AREA | awk '{printf("%.2fE+06",$1)}'`

  # Locate the H08 grid cell for the observation coordinates and calculate its upstream area.
  L=`htid $ARG lonlat $LONOBS $LATOBS | awk '{print $3}'`
  LONH08=`htid $ARG l $L | awk '{print $1}'`
  LATH08=`htid $ARG l $L | awk '{print $2}'`
  TEMP=temp${SUF}
  htcatchment $ARG lonlat $FLWDIR $RIVSEQ $RIVNUM $TEMP $LONH08 $LATH08 > /dev/null
  htmask $ARG $GRDARA $TEMP eq 1 $TEMP
  AREAH08=`htstat $ARG sum $TEMP | awk '{print $1}'`

  echo $NUM $STNNAME $RIVNAME $LONOBS $LATOBS $AREAOBS \
      $LONH08 $LATH08 $AREAH08 $STNID >> $STNLST

  OBSTXT=${RGN}${VER}000000${NUM}.txt
  OBS=$DIROBSD/$OBSTXT
  if [ -f $OBS ]; then rm $OBS; fi
  YR=$YEARMIN
  while [ $YR -le $YEARMAX ]; do
    FEB=`htcal $YR 2`
    if [ $FEB -eq 29 ]; then
      NDAYS=366
    else
      NDAYS=365
    fi
    CSV=$DIROBS/$STNID/qd/$YR.csv
    # Skip the CSV header, write date and discharge only, and check the year's day count.
    awk -F, -v ndays=$NDAYS '
      NR==1 {next}
      {
        gsub(/\r$/, "", $2)
        split($1,date,"/")
        if ($2=="" || $2=="-" || $2+0==-9999) {
          flow="-9999"
        } else {
          flow=sprintf("%.2f",$2)
        }
        printf "%s %d %d %s\n",date[1],date[2],date[3],flow
        count++
      }
      END {
        if (count!=ndays) {
          print "Expected " ndays " daily rows; got " count > "/dev/stderr"
          exit 1
        }
      }
    ' $CSV >> $OBS
    YR=`expr $YR + 1`
  done

  # Convert the daily series into monthly discharge output.
  httimetxt ${OBS}DY ${DIROBSM}/${OBSTXT}MO > /dev/null
  NUM=`expr $NUM + 1`
done
