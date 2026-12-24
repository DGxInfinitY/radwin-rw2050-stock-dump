Flask Packages
=======
## Create Virtual Environment

To create environment of packages that relevant only to current project,
we need to create Virtual Environment using:
'pip install virtualenv' command.

Than, create the actual new Environment using:
`virtualenv <ENV_NAME>` command.

Than, run the file:
`<ENV_NAME>\scripts\activate.bat`

## Create Packages Dependencies File

Finally, we can use the command:
`pip freeze > requirements.txt`
to create a 'requirements' dependency file.

And we can use the command:
`pip install -r requirements.txt`
to install dependencies from existing file.

Main App
=======
## Running

To run the app execute the following command:
`python runserver.py`


## Testing
 1. To create tests for some modules add 'tests' folder in the module's folder.
 2. Inside 'tests' folder create file with prefix name 'tests'.
             

To execute tests, from main folder use the command:
`nose2 -v`

To execute coverage, from main folder use the command:
`coverage run -m nose2 -v` 

To execute coverage terminal report, from main folder as terminal report use the command:
`coverage report`

To execute coverage HTML report, from main folder as terminal report use the command:
`coverage html`






