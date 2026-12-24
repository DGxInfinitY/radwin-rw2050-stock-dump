#######################################################################
##############		hostapd.conf 802.1x support			##############
##############		Amit Y Talmor 						##############
##############		14 jul 19							##############
######################################################################

############## Import for command line argument
import sys
import os
import re
import json

#definitions as in Apps\Modules\8021xHandler\8021XHandlerDefinitions.h
_JSON_FORMAT_AUTH_RE_AUTHENTICATION_  	= "RadiusReAuthPeriod"          
_JSON_FORMAT_AUTH_SERVERS_				= "RadiusAuthenticationServers" 
_JSON_FORMAT_RADIUS_IP_  				= "RadiusIp"                    
_JSON_FORMAT_RADIUS_PORT_  				= "RadiusPort"                  
_JSON_FORMAT_RADIUS_SECRET_ 			= "RadiusSecret"                
_JSON_FORMAT_ACC_SERVERS_				= "RadiusAccountingServers"     
_JSON_FORMAT_ACC_SERIAL_  				= "RadiusAccSerialNum"          
_JSON_FORMAT_ACC_VLAN_  				= "RadiusAccVlanId"             
_JSON_FORMAT_ACC_NAS_  					= "RadiusAccNasId"              
_JSON_FORMAT_ACC_MODE_  				= "RadiusAccMode"               

############## Check that a file name has been passed as an argument ayt missing FORMAT 
NUM_PARAMS=3
if (len(sys.argv) != NUM_PARAMS):
	print("Missing file name argument - usage:python hostap_conf.py hostapd.conf Json_configuration");
	sys.exit(-1)

############## Save file path to variable 
hostapdConfFile = sys.argv[1]
Json_dictionary = json.loads(sys.argv[2])


def AddGenralDefinitions(output_file):
	output_file.write("##General Definitions\n");
	output_file.write("interface=eth0\n");
	output_file.write("driver=wiredhws\n");
	output_file.write("ieee8021x=1\n");
	output_file.write("logger_syslog=-1\n");
	output_file.write("logger_syslog_level=0\n");
	output_file.write("debug=2\n");
	output_file.write("logger_stdout=-1\n");
	output_file.write("logger_stdout_level=0\n");
	output_file.write("radius_server_retries=10\n");
	output_file.write("radius_max_retry_wait=3\n");

def AddEAPDefinitions(output_file):
	output_file.write("##EAP Definitions\n");
	output_file.write("eap_reauth_period={0}\n".format(Json_dictionary[_JSON_FORMAT_AUTH_RE_AUTHENTICATION_]));
	output_file.write("eapol_version=2\n");
	output_file.write("ap_max_inactivity=64000\n");
	output_file.write("fragm_threshold=1400\n");
	output_file.write("fragment_size=1400\n");
	

def AddRadiusDefinitions(output_file):
	output_file.write("##Radius Definitions\n");
	output_file.write("own_ip_addr=127.0.0.1\n");

#for each server:
	for server in Json_dictionary[_JSON_FORMAT_AUTH_SERVERS_]:
		output_file.write("auth_server_addr={0}\n".format(server[_JSON_FORMAT_RADIUS_IP_]));
		output_file.write("auth_server_port={0}\n".format(server[_JSON_FORMAT_RADIUS_PORT_]));
		output_file.write("auth_server_shared_secret={0}\n".format(server[_JSON_FORMAT_RADIUS_SECRET_]));
	
	

def AddAccountingDefinitons(output_file):
	output_file.write("radwin_custom_radius_acct_msg_format=1\n");
	output_file.write("radwin_serial_number={0}\n".format(Json_dictionary[_JSON_FORMAT_ACC_SERIAL_]));
	output_file.write("radwin_vlan_attr={0}\n".format(Json_dictionary[_JSON_FORMAT_ACC_VLAN_]));
	output_file.write("radwin_nas_identifier={0}\n".format(Json_dictionary[_JSON_FORMAT_ACC_NAS_]));
	
	#for each server:
	for server in Json_dictionary[_JSON_FORMAT_ACC_SERVERS_]:
		output_file.write("acct_server_addr={0}\n".format(server[_JSON_FORMAT_RADIUS_IP_]));
		output_file.write("acct_server_port={0}\n".format(server[_JSON_FORMAT_RADIUS_PORT_]));
		output_file.write("acct_server_shared_secret={0}\n".format(server[_JSON_FORMAT_RADIUS_SECRET_]));


#################################### MAIN:  #######################
 
#open write file(_tmp_)
hostapd_conf_NewFile		 = open(hostapdConfFile,"w")

AddGenralDefinitions(hostapd_conf_NewFile)

AddEAPDefinitions(hostapd_conf_NewFile)

AddRadiusDefinitions(hostapd_conf_NewFile)

if (Json_dictionary[_JSON_FORMAT_ACC_MODE_] == 2):
	AddAccountingDefinitons(hostapd_conf_NewFile)

#close files
hostapd_conf_NewFile.close()

