radwin_logging
========

Python API for logging using radwin's tools.

Works on Python 2.7 and 3.4+.

Example API Usage
-----------------
A simple program that uses radwin_logging:

With observer:

    import time
    from radwin_logging import logging 
    from radwin_logging import start_logging_configs_observer

    if __name__ == "__main__":
        logger = logging.getLogger("myapp")
        start_logging_configs_observer(logger)
        
        while(True):
            time.sleep(2)
            logger.debug('Running my app')
            logger.debug('My tagged log', extra={'tags',['my_tag', 'my_second_tag']})

Without observer:

    import time
    from radwin_logging import logging 
    from radwin_logging import load_logger_configuration

    if __name__ == "__main__":
        logging.basicConfig()
        logger = logging.getLogger("myapp")
        load_logger_configuration(logger)
        
        while(True):
            time.sleep(2)
            logger.debug('Running my app')

Installation  TBD!!!
------------
Install from PyPI using ``pip``:

    $ python -m pip install watchdog

    # or to install the watchmedo utility:
    $ python -m pip install watchdog[watchmedo]

Install from source:

    $ python -m pip install -e .

    # or to install the watchmedo utility:
    $ python -m pip install -e ".[watchmedo]"

Documentation  TBD!!!
-------------
You can browse the latest release documentation_ online.


Supported Platforms  TBD!!!
-------------------
* Linux 2.6 (inotify)
* Mac OS X (FSEvents, kqueue)
* FreeBSD/BSD (kqueue)
* Windows (ReadDirectoryChangesW with I/O completion ports;
  ReadDirectoryChangesW worker threads)
* OS-independent (polling the disk for directory snapshots and comparing them
  periodically; slow and not recommended)

Note that when using watchdog with kqueue, you need the
number of file descriptors allowed to be opened by programs
running on your system to be increased to more than the
number of files that you will be monitoring. The easiest way
to do that is to edit your ``~/.profile`` file and add
a line similar to::

Dependencies  TBD!!!
------------
1. Python 2.7, 3.4 or above.
2. pathtools_
3. watchdog_ (only on Mac OS X)
