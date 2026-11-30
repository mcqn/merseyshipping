merseyshipping
==============

Ruby script to receive AIS messages over UDP from [AIS Catcher](https://www.aiscatcher.org/) and post details to Mastodon.

Expects two environment variables to be set for the Mastodon publishing:

* `MASTODON_SITE` - the URL prefix for the Mastodon instance you're publishing to; e.g. "https://mastodon.social"
* `MASTODON_BEARER_TOKEN` - the access token from an "app" you've created on the Mastodon account updates should be published to



### Previous readme from the ShipAIS.com/Twitter version.

Simple ruby script to watch ShipAIS.com and tweet whenever boats leave or enter the river Mersey

Comes with a simple etc/init.d script to allow it to be integrated into monit for montioring, but for simple usage...

 1. cp config.example.yaml config.yaml
 1. Edit config.yaml to contain your Twitter OAuth API keys
 1. ./MerseyTwitterer.rb config.yaml

For more background, see https://twitter.com/merseyshipping or http://www.mcqn.com/weblog/connecting_river_mersey_twitter

## Deploying with Docker

For more advanced use you might want to deploy it as a Docker container.

N.B. You might need to run the docker commands with sudo, depending on your setup

 1. Build the image

    docker build -t mcqnltd/merseyshipping .

 1. Configure your settings.  In the Docker version it uses environment variables rather than the config.yaml file

    cp config.example.env config.env

 1. Edit config.env to contain your Twitter OAuth API keys
 1. Run the image

    docker run --env-file=config.env --name merseyshipping --rm -t -d mcqnltd/merseyshipping

 1. To run it automatically with upstart

    sudo cp merseyshipping.conf /etc/init/
    sudo initctl reload-configuration
    sudo start merseyshipping

 1. To run it automatically with systemd

    sudo cp merseyshipping.service /lib/systemd/system/
    sudo systemctl enable merseyshipping
    sudo systemctl daemon-reload 
    sudo service merseyshipping start
