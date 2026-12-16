//
//  WirelessConnectionHandler.swift
//  AltKit
//
//  Created by Riley Testut on 6/1/20.
//  Copyright © 2020 Riley Testut. All rights reserved.
//

import AppKit
import Foundation
import Network

extension WirelessConnectionHandler
{
    public enum State
    {
        case notRunning
        case connecting
        case running(NWListener.Service)
        case failed(Swift.Error)
    }
}

public class WirelessConnectionHandler: ConnectionHandler
{
    public var connectionHandler: ((Connection) -> Void)?
    public var disconnectionHandler: ((Connection) -> Void)?
    
    public var stateUpdateHandler: ((State) -> Void)?
    
    public private(set) var state: State = .notRunning {
        didSet {
            self.stateUpdateHandler?(self.state)
        }
    }
    
    private var listener: NWListener?
    private var wakeObserver: NSObjectProtocol?
    private let dispatchQueue = DispatchQueue(label: "io.altstore.WirelessConnectionListener", qos: .utility)
    
    public init()
    {
        self.wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.dispatchQueue.async { [weak self] in
                guard let self = self, self.listener != nil else { return }
                self.replaceListener()
            }
        }
    }

    deinit
    {
        if let observer = self.wakeObserver
        {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
        }
        self.listener?.cancel()
    }

    public func startListening()
    {
        self.dispatchQueue.async {
            switch self.state
            {
            case .notRunning, .failed: self.replaceListener()
            default: break
            }
        }
    }

    public func stopListening()
    {
        self.dispatchQueue.async {
            self.listener?.cancel()
            self.listener = nil
            self.state = .notRunning
        }
    }
}

private extension WirelessConnectionHandler
{
    // A cancelled listener cannot be started again. Keep established connections alive.
    func replaceListener()
    {
        self.listener?.cancel()
        self.listener = nil
        do
        {
            let listener = try self.makeListener()
            self.listener = listener
            self.state = .connecting
            listener.start(queue: self.dispatchQueue)
        }
        catch
        {
            self.state = .failed(error)
        }
    }

    func makeListener() throws -> NWListener
    {
        let listener = try NWListener(using: .tcp)
        
        let service: NWListener.Service
        
        if let serverID = UserDefaults.standard.serverID?.data(using: .utf8)
        {
            let txtDictionary = ["serverID": serverID]
            let txtData = NetService.data(fromTXTRecord: txtDictionary)
            
            service = NWListener.Service(name: nil, type: ALTServerServiceType, domain: nil, txtRecord: txtData)
        }
        else
        {
            service = NWListener.Service(type: ALTServerServiceType)
        }
        
        listener.service = service
        
        listener.serviceRegistrationUpdateHandler = { [weak self, weak listener] (serviceChange) in
            guard let self = self, let listener = listener, self.listener === listener else { return }
            switch serviceChange
            {
            case .add(.service(let name, let type, let domain, _)):
                let service = NWListener.Service(name: name, type: type, domain: domain, txtRecord: nil)
                self.state = .running(service)
                
            default: break
            }
        }
        
        listener.stateUpdateHandler = { [weak self, weak listener] (state) in
            guard let self = self, let listener = listener, self.listener === listener else { return }
            switch state
            {
            case .ready: break
            case .waiting, .setup: self.state = .connecting
            case .cancelled: self.state = .notRunning
            case .failed(let error): self.state = .failed(error)
            @unknown default: break
            }
        }
        
        listener.newConnectionHandler = { [weak self, weak listener] (connection) in
            guard let self = self, let listener = listener, self.listener === listener else {
                connection.cancel()
                return
            }
            self.prepare(connection)
        }
        
        return listener
    }
    
    func prepare(_ nwConnection: NWConnection)
    {
        print("Preparing:", nwConnection)
        
        // Use same instance for all callbacks.
        let connection = NetworkConnection(nwConnection)
        
        nwConnection.stateUpdateHandler = { [weak self] (state) in
            switch state
            {
            case .setup, .preparing: break
                
            case .ready:
                print("Connected to client:", connection)
                self?.connectionHandler?(connection)
                
            case .waiting:
                print("Waiting for connection...")
                
            case .failed(let error):
                print("Failed to connect to service \(nwConnection.endpoint).", error)
                self?.disconnect(connection)
                
            case .cancelled:
                self?.disconnect(connection)
                
            @unknown default: break
            }
        }
        
        nwConnection.start(queue: self.dispatchQueue)
    }
    
    func disconnect(_ connection: Connection)
    {
        connection.disconnect()
        
        self.disconnectionHandler?(connection)
        
        if let networkConnection = connection as? NetworkConnection
        {
            networkConnection.nwConnection.stateUpdateHandler = nil
        }
    }
}
