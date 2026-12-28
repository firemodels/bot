#!/bin/bash

CURDIR=`pwd`
if [ "$GH_FDS_TAG" == "" ]; then
  echo "***error: GH_FDS_TAG variable not defined"
  exit 1
fi

cd ../../fds/Manuals || exit 1
MANDIR=`pwd`

DIR=$HOME/.firebot
if [ ! -d $DIR ]; then
  mkdir $DIR || exit 1
fi

rm -f $DIR/FDS_Summary.tar
tar cvf $DIR/FDS_Summary.tar --exclude 'FDS_Summary/manuals' FDS_Summary >& /dev/null || exit 1
echo ***Uploading FDS_Summary.tar
gh release upload $GH_FDS_TAG $DIR/FDS_Summary.tar -R github.com/$GH_OWNER/$GH_REPO --clobber
upload_status=$?

cd $CURDIR || exit 1
exit "$upload_status"
