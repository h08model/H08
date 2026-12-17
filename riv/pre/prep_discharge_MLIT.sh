#!/bin/sh
############################################################
#to   prepare MLIT discharge data from CSV
############################################################
# Basic Settings (Edit here if you wish)
############################################################
RGN=KYSY
#RGN=NKKJ
YEARMIN=2014
YEARMAX=2014
VER=____

STNS="Senoshita(Chikugo)309061289901190 Takaoka(Oyodo)309141289916060 Yokoishi(Kuma)309111289909070 Miwa(Gokase)309161289917020 Shiratakibashi(Oono)309181289913030 Jonan(Midori)309101289908030 Hinodebashi(Onga)309011289902050 Tamana(Kikuchi)309081289911080 Sendai(Sendai)309121289918160 Kuranobashi(Sendai)309121289918130" #Kyusyu
#STNS="Noguchi(Naka)303021283322040 Koubori(Naka)303021283322050 Koguchi(Naka)303021283322060 Kurobane(Naka)303021283322070 Yamagata(Kuji)303011283322010 Tomioka(Kuji)303011283322020 Nukada(Kuji)303011283322030 Sakakibashi(Kuji)303011283322050" #NakaKuji

# Enter values in the same order as STNS. Coordinates are D:M:S; areas are km2.
STNLON="130:29:40 131:18:04 130:39:22 131:37:09 131:38:56 130:44:21 130:43:55 130:34:59 130:18:38 130:23:22"
STNLAT="33:19:09 31:57:05 32:27:44 32:33:47 33:09:42 32:44:05 33:44:59 32:56:18 31:49:24 31:51:22"
STNAREA="2295.00 1564.00 1856.00 1044.00 1381.00 681.00 695.00 906.00 1425.00 1153.00"


MAP=.kyusyu
#MAP=.NakaKuji
DIROBS=../../riv/org
DIROBSD=../../riv/dat/riv_disD
DIROBSM=../../riv/dat/riv_disM
DIRLST=../../riv/dat/stn_lst_
STNLST=$DIRLST/stnlst${MAP}.txt
############################################################
# Geographical Setting
############################################################
L=32400
XY="180 180"
L2X=../../map/dat/l2x_l2y_/l2x.ks1.txt
L2Y=../../map/dat/l2x_l2y_/l2y.ks1.txt
LONLAT="129 132 31 34"
ARG="$L $XY $L2X $L2Y $LONLAT"
SUF=.ks1
MAP=.kyusyu

# Naka and Kuji river
#L=14400
#XY="120 120"
#L2X=../../map/dat/l2x_l2y_/l2x.nk1.txt
#L2Y=../../map/dat/l2x_l2y_/l2y.nk1.txt
#LONLAT="139 141 36 38"
#ARG="$L $XY $L2X $L2Y $LONLAT"
#SUF=.nk1
#MAP=.NakaKuji

GRDARA=../../map/dat/grd_ara_/grdara${SUF}
FLWDIR=../../map/dat/flw_dir_/flwdir${MAP}${SUF}
RIVSEQ=../../map/out/riv_seq_/rivseq${MAP}${SUF}
RIVNUM=../../map/out/riv_num_/rivnum${MAP}${SUF}
############################################################
# Job
############################################################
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
        print date[1],date[2],date[3],$2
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
