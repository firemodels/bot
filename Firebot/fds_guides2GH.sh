#!/bin/bash
CURDIR=`pwd`
if [ "$GH_FDS_TAG" == "" ]; then
  echo "***error: GH_FDS_TAG variable not defined"
  exit 1
fi

cd ../../fds || exit 1
FDSREPO=`pwd`

MANDIR=$FDSREPO/Manuals
cd $CURDIR || exit 1

cd $CURDIR/../../smv || exit 1
SMVREPO=`pwd`

UPLOADINFO ()
{
  FDSINFO=FDS_INFO$.txt
  DIR=$HOME/.firebot
  echo ***Uploading $FDSINFO
  cd $FDSREPO || return 1
  F_HASH=`git rev-parse --short HEAD` || return 1
  F_REVISION=`git describe --abbrev=7 --long --dirty` || return 1
  cd $SMVREPO || return 1
  S_HASH=`git rev-parse --short HEAD` || return 1
  S_REVISION=`git describe --abbrev=7 --long --dirty` || return 1
  echo "FDS_HASH     $F_HASH"      > $DIR/$FDSINFO
  echo "FDS_REVISION $F_REVISION" >> $DIR/$FDSINFO
  echo "SMV_HASH     $S_HASH"     >> $DIR/$FDSINFO
  echo "SMV_REVISION $S_REVISION" >> $DIR/$FDSINFO
  gh release upload $GH_FDS_TAG $DIR/$FDSINFO -R github.com/$GH_OWNER/$GH_REPO --clobber
  local result=$?
  rm -f $DIR/$FDSINFO
  return "$result"
}

UPLOADGUIDE ()
{
  FILE=$1
  FULLFILE=$MANDIR/$FILE/${FILE}.pdf
  if [ -e $FULLFILE ]; then
    echo ***Uploading $FILE
    gh release upload $GH_FDS_TAG $FULLFILE -R github.com/$GH_OWNER/$GH_REPO --clobber
  else
    echo ***error: $FULLFILE not found
    return 1
  fi
}

UPLOADFIGURES ()
{
  DIRECTORY=$1
  FILE=$2

  TARHOME=$HOME/.firebot
  mkdir -p $TARHOME || return 1
  cd $MANDIR/$DIRECTORY/SCRIPT_FIGURES || return 1
  tarfile=${FILE}_figures.tar
  rm -f $TARHOME/$tarfile
  rm -f $TARHOME/$tarfile.gz
  tar cvf $TARHOME/$tarfile . &> /dev/null || return 1
  cd $TARHOME || return 1
  gzip $tarfile || return 1
  echo ***Uploading $tarfile.gz
  gh release upload $GH_FDS_TAG $TARHOME/$tarfile.gz -R github.com/$GH_OWNER/$GH_REPO --clobber
}
upload_status=0
UPLOADGUIDE FDS_Config_Management_Plan    || upload_status=1
UPLOADGUIDE FDS_Technical_Reference_Guide || upload_status=1
UPLOADGUIDE FDS_User_Guide                || upload_status=1
UPLOADGUIDE FDS_Validation_Guide          || upload_status=1
UPLOADGUIDE FDS_Verification_Guide        || upload_status=1
UPLOADFIGURES FDS_Technical_Reference_Guide FDS_TG   || upload_status=1
UPLOADFIGURES FDS_User_Guide                FDS_UG   || upload_status=1
UPLOADFIGURES FDS_Validation_Guide          FDS_VALG || upload_status=1
UPLOADFIGURES FDS_Verification_Guide        FDS_VERG || upload_status=1
UPLOADINFO || upload_status=1
cd $CURDIR || upload_status=1
exit "$upload_status"
