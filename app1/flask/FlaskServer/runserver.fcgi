#!/usr/bin/python
from flup.server.fcgi import WSGIServer
from FlaskServer import app
import FlaskServer.oem_copy as oem_copy

if __name__ == '__main__':
   oem_copy
   WSGIServer(app, bindAddress='/tmp/fcgi.sock', multithreaded=False, maxThreads=oem_copy.NUM_OF_THREADS,
              multiprocess=False).run()