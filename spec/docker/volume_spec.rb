# frozen_string_literal: true

require 'spec_helper'

SingleCov.covered! uncovered: 1

# Volume requests are actually slow enough to occasionally not work
# Use sleep statements to manage that
describe Docker::Volume, :docker_1_9 do
  let(:name) { "ArbitraryNameForTheRakeTestVolume" }

  describe '.create' do
    let(:volume) { Docker::Volume.create(name) }

    after { volume.remove }

    it 'creates a volume' do
      expect(volume.id).to eq(name)
    end
  end

  describe '.get' do
    let(:volume) { Docker::Volume.get(name) }

    before { Docker::Volume.create(name); sleep 1 }
    after { volume.remove }

    it 'gets volume details' do
      expect(volume.id).to eq(name)
      expect(volume.info).to_not be_empty
    end
  end

  describe '.all' do
    after { Docker::Volume.get(name).remove }

    it 'gets a list of volumes' do
      expect { Docker::Volume.create(name); sleep 1 }.to change { Docker::Volume.all.length }.by(1)
    end
  end

  describe '.all with options' do
    let(:connection) { Docker::Connection.new('http://localhost:2375', {}) }
    let(:options) { { filters: '{"dangling":["true"]}' } }

    it 'passes the options to the request' do
      expect(connection).to receive(:get).with('/volumes', options).and_return('{"Volumes":null}')
      expect(Docker::Volume.all(options, connection)).to eq([])
    end
  end

  describe '.prune', :docker_17_03 => true do
    it 'prune volumes' do
      expect { Docker::Volume.prune }.not_to raise_error
    end
  end

  describe '#remove' do
    it 'removes a volume' do
      volume = Docker::Volume.create(name)
      sleep 1
      expect { volume.remove }.to change { Docker::Volume.all.length }.by(-1)
    end

    context 'when the volume comes from another connection' do
      let(:connection) { Docker::Connection.new('http://localhost:2375', {}) }
      let(:volume) { Docker::Volume.send(:new, connection, 'Name' => name) }

      it 'removes it there and passes the options' do
        expect(connection).to receive(:delete).with("/volumes/#{name}", { force: true })
        volume.remove(force: true)
      end
    end
  end
end
