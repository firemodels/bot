#!/bin/bash

# The Smokebot script is part of an automated continuous integration system.
# Consult the FDS Config Management Plan for more information.

#---------------------------------------------
#                   usage
#---------------------------------------------

function usage {
echo "Verification testing script for smokeview"
echo ""
echo "Options:"
echo ""
echo "-f - force smokebot to run"
echo "-F build - use fds apps from directory build"
echo "-G rootdir - specify github root directory"
echo "-h - display this output"
echo "-k - kill smokebot if it is running"
echo "-m email_address - send results to one email address [default: ${mailToSMV:-}]"
echo "-M - make movies"
echo "-o - specify GH_OWNER when uploading manuals. [default: $GH_OWNER]"
echo "-q queue [default: $QUEUE]"
echo "-r - specify GH_REPO when uploading manuals. [default: $GH_REPO]"
echo "-R release_type (master, release or test) - clone fds, exp, fig, out"
echo "   and smv repos.  fds and smv repos will be checked out with"
echo "   a branch named master, release or test [default: master]"
echo "-t sender - set the mail sender address"
echo "-U - upload guides"
echo "-w directory - web directory containing summary pages"
exit
}

#---------------------------------------------
#                   LIST_DESCENDANTS
#---------------------------------------------

LIST_DESCENDANTS ()
{
  if [ "$1" != "" ]; then
    local children=$(pgrep -P $1)

    for pid in $children
    do
      LIST_DESCENDANTS $pid
    done
    echo "$children"
  fi
}

#VVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVV
#                             beginning of run_smokebot.sh
#^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

#*** location of smokebot processor id

mkdir -p  ~/.smokebot
smokebot_pid=~/.smokebot/smokebot_pid

#*** make sure smokebot is started in the right location

CURDIR=`pwd`
if [ -x run_smokebot.sh ]; then
  cd $CURDIR
else
  echo "***error: smokebot not running in the directory containing smokebot scripts"
  exit
fi

#*** define initial values

SIZE=
KILL_SMOKEBOT=
MOVIE=
UPLOAD=
FORCE=
FORCECLONE=
CLONE_REPOS=
WEB_DIR=
FOPT=
CPUS_PER_TASK=
MAILTO=$mailToSMV
REPLYTO=

REPOROOT=
if [[ -d ../../bot ]]; then
  cd ../..
  REPOROOT=`pwd`
fi
if [[ "$REPOROOT" == "" ]] && [[ -d ../../../bot ]]; then
  cd ../../..
  REPOROOT=`pwd`
fi

WEB_ROOT=/opt/www/html
if [ ! -d $WEB_ROOT ]; then
  WEB_ROOT=/var/www/html
fi
if [ ! -d $WEB_ROOT ]; then
  WEB_ROOT=
fi

#*** default queue

QUEUE=firebot

#*** parse command line options

while getopts 'fF:G:hJkm:Mo:q:r:R:s:t:T:Uw:W:' OPTION
do
case $OPTION  in
  f)
   FORCE=1
   ;;
  F)
   FOPT="-F $OPTARG"
   ;;
  G)
   REPOROOT="$OPTARG"
   ;;
  h)
   usage
   ;;
  J)
   :
   ;;
  k)
   KILL_SMOKEBOT=1
   ;;
  m)
   MAILTO="-m $OPTARG"
   ;;
  M)
   MOVIE="-M"
   ;;
  o)
   export GH_OWNER="$OPTARG"
   ;;
  q)
   QUEUE="$OPTARG"
   ;;
  r)
   export GH_REPO="$OPTARG"
   ;;
  R)
   CLONE_REPOS="$OPTARG"
   ;;
  t)
   REPLYTO="$OPTARG"
   ;;
  T)
   CPUS_PER_TASK="-T $OPTARG"
   ;;
  U)
   UPLOAD="-U"
   ;;
  w)
   WEB_DIR="$OPTARG"
   ;;
  W)
   WEB_ROOT="$OPTARG"
   ;;
  \?)
  echo "***error: unknown option entered. aborting smokebot"
  exit 1
esac
done
shift $(($OPTIND-1))

if [ "$MAILTO" == "" ]; then
  REPLYTO=
fi

if ! command -v squeue >/dev/null 2>&1; then
  echo '***error: squeue command not found.' >&2
  exit 1
fi

if [ "$REPOROOT" == "" ]; then
  echo "***error: root directory not defined"
  echo "          use -G reporoot_path to specify directory containing repos"
  exit
else
  if [ ! -d $REPOROOT ]; then
    echo "***error repo root directory $REPOROOT does not exist"
    exit
  fi
fi
REPOROOTOPT="-G $REPOROOT"

if [ "$WEB_DIR" == "" ]; then
  WEB_DIR=`basename $REPOROOT`
  EXT="${WEB_DIR##*_}"
  if [ "$EXT" != "" ]; then
    WEB_DIR=$EXT
  fi
  WEB_DIR=`whoami`/$WEB_DIR
fi

if [ "$WEB_ROOT" == "" ]; then
  WEB_DIR=
fi

if [ "$CLONE_REPOS" != "" ]; then
  CLONE_REPOS="-R $CLONE_REPOS"
fi

if [ "$WEB_DIR" != "" ]; then
  WEB_DIR="-w $WEB_DIR"
fi
if [ "$WEB_ROOT" != "" ]; then
  WEB_ROOT="-W $WEB_ROOT"
fi

#*** kill smokebot

if [ "$KILL_SMOKEBOT" == "1" ]; then
  if [ -e $smokebot_pid ]; then
    PID=`head -1 $smokebot_pid`

    echo killing smokebot processes descended from: $PID
    JOBS=$(LIST_DESCENDANTS $PID)
    if [ "$JOBS" != "" ]; then
      echo killing processes invoked by smokebot: $JOBS
      kill -9 $JOBS
    fi

    JOBIDS=`squeue -o "%.18j %.8u %.2t" | grep SB_ | awk -v user="$USER" '{if($2==user){print $1}}' | awk -F'.' '{print $1}'`
    if [ "$JOBIDS" != "" ]; then
      echo killing smokebot jobs with Id: $JOBIDS
      scancel $JOBIDS
    fi
    
    echo "killing smokebot (PID=$PID)"
    kill -9 $PID

    echo smokebot process $PID killed
    rm -f $smokebot_pid
  else
    echo smokebot not running
  fi
  exit
fi

#*** make sure smokebot is not already running

if [ "$FORCE" == "" ]; then
  if [ -e $smokebot_pid ] ; then
    echo "***error: smokebot is running.  If this is not the case rerun run_smokebot.sh"
    echo "using the -f option or remove the lock file at $smokebot_pid."
    if [ "$MAILTO" != "" ]; then="
      if [ "$REPLYTO" != "" ]; then
        REPLYTO="-r $REPLYTO"
      fi
      echo "Smokebot was unable to start.  Another instance was already running or it did not complete successfully"  | mail -s "error: smokebot failed to start" $REPLYTO $MAILTO > /dev/null
    else
      echo "Smokebot was unable to start.  Another instance was already running or it did not complete successfully"
    fi
    exit 1
  fi
fi

QUEUE="-q $QUEUE"

#*** run smokebot

touch $smokebot_pid
cd $CURDIR
if [ "$REPLYTO" != "" ]; then
  REPLYTO="-t $REPLYTO"
fi
./smokebot.sh $SIZE $CPUS_PER_TASK $CLONE_REPOS $REPOROOTOPT $FOPT $FORCECLONE $WEB_DIR $WEB_ROOT $QUEUE $UPLOAD $REPLYTO $MAILTO $MOVIE "$@"
rm -f $smokebot_pid
