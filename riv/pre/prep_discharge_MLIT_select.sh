#!/bin/sh
############################################################
# Select the MLIT discharge preparation method.
############################################################
# Set 1 for annual-table retrieval, or 2 for CSV input.
OPTION=1

# Basic Settings (Edit here if you wish)
RGN=KYSY
#RGN=NKKJ
YEARMIN=2014
YEARMAX=2016
VER=____

STNS="Senoshita(Chikugo)309061289901190 Takaoka(Oyodo)309141289916060 Yokoishi(Kuma)309111289909070 Miwa(Gokase)309161289917020 Shiratakibashi(Oono)309181289913030 Jonan(Midori)309101289908030 Hinodebashi(Onga)309011289902050 Tamana(Kikuchi)309081289911080 Sendai(Sendai)309121289918160 Kuranobashi(Sendai)309121289918130"


# Coordinates are D:M:S and areas are km2, in the same order as STNS.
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
############################################################
# Input
############################################################
GRDARA=../../map/dat/grd_ara_/grdara${SUF}
FLWDIR=../../map/dat/flw_dir_/flwdir${MAP}${SUF}
RIVSEQ=../../map/out/riv_seq_/rivseq${MAP}${SUF}
RIVNUM=../../map/out/riv_num_/rivnum${MAP}${SUF}
MLIT_CONFIGURED=1

export OPTION RGN YEARMIN YEARMAX VER STNS STNLON STNLAT STNAREA
export MAP DIROBS DIROBSD DIROBSM DIRLST STNLST
export L XY L2X L2Y LONLAT ARG SUF GRDARA FLWDIR RIVSEQ RIVNUM MLIT_CONFIGURED
############################################################
# Job 
############################################################
SCRIPT_DIR=$(CDPATH= cd "$(dirname "$0")" && pwd)
cd "$SCRIPT_DIR" || exit 1

case "$OPTION" in
  1)
    exec ./prep_discharge_MLIT_option1.sh
    ;;
  2)
    exec ./prep_discharge_MLIT_option2.sh
    ;;
  *)
    echo "Set OPTION to 1 or 2." >&2
    exit 1
    ;;
esac
