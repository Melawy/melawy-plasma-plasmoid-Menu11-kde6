#!/bin/bash

journalctl --user -b 0 | grep "menu11" > journal.log

echo "Finish!"
